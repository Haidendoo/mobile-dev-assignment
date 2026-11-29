import {ChallengeError, validateActions, replay, digest} from "../_shared/replay.ts";
import levels from "../_shared/levels.json" with {type:"json"};

const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const response=(body:unknown,status=200)=>Response.json(body,{status});
Deno.serve(async (req:Request)=>{
  try {
    if (req.method!=="POST") return response({code:"PT405",message:"METHOD_NOT_ALLOWED"},405);
    const authorization=req.headers.get("authorization");
    if (!authorization?.startsWith("Bearer ")) throw new ChallengeError(401,"AUTH_REQUIRED");
    // Explicit provider verification derives the actor independently of body input.
    const base=Deno.env.get("SUPABASE_URL")!;
    const auth=await fetch(base+"/auth/v1/user",{
      headers:{authorization,apikey:Deno.env.get("SUPABASE_ANON_KEY")!},
      signal:AbortSignal.timeout(10000),
    });
    if (!auth.ok) throw new ChallengeError(401,"AUTH_REQUIRED");
    const user=await auth.json();
    if (!uuid.test(user.id ?? "") || user.role!=="authenticated") throw new ChallengeError(401,"AUTH_REQUIRED");
    // Bound the actual streamed bytes, including requests without Content-Length.
    const reader=req.body?.getReader();
    if (!reader) throw new ChallengeError(400,"INVALID_ARGUMENT");
    let length=0;
    const chunks:Uint8Array[]=[];
    while (true) {
      const {done,value}=await reader.read();
      if (done) break;
      length+=value.length;
      if (length>262144) { await reader.cancel(); throw new ChallengeError(413,"PAYLOAD_TOO_LARGE"); }
      chunks.push(value);
    }
    const bytes=new Uint8Array(length);
    let offset=0;
    for (const chunk of chunks) {bytes.set(chunk,offset);offset+=chunk.length;}
    let body;
    try {body=JSON.parse(new TextDecoder().decode(bytes));} catch {throw new ChallengeError(400,"INVALID_ARGUMENT");}
    if (!body || Object.keys(body).sort().join(",")!=="actions,room_id,submission_id" ||
        !uuid.test(body.room_id) || !uuid.test(body.submission_id)) throw new ChallengeError(400,"INVALID_ARGUMENT");
    const actions=validateActions(body.actions);
    const hash=await digest(body.room_id,actions);
    const key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    async function rpc(name:string,params:unknown) {
      const result=await fetch(base+"/rest/v1/rpc/"+name,{
        method:"POST",headers:{"content-type":"application/json",apikey:key,authorization:"Bearer "+key},
        body:JSON.stringify(params),signal:AbortSignal.timeout(10000),
      });
      const data=await result.json();
      if (!result.ok) {
        if (result.status>=500) throw new ChallengeError(503,"SERVER_ERROR");
        throw new ChallengeError(result.status,data.message ?? "SERVER_ERROR");
      }
      return data;
    }
    const params={p_actor:user.id,p_room_id:body.room_id,p_submission_id:body.submission_id,p_digest:hash};
    const context=await rpc("challenge_submission_context",params);
    if (context.receipt) return response(context.receipt);
    const level=levels.levels.find(l=>l.id===context.level_id && l.version===context.level_version);
    if (!level) throw new ChallengeError(422,"UNKNOWN_LEVEL_VERSION");
    const steps=replay(level.map,actions);
    return response(await rpc("finalize_challenge",{...params,p_actions:actions,p_verified_steps:steps}));
  } catch (error) {
    if (error instanceof ChallengeError) {
      return response({code:"PT"+error.status,message:error.code,details:null,hint:null},error.status);
    }
    return response({code:"PT503",message:"SERVER_ERROR",details:null,hint:null},503);
  }
});
