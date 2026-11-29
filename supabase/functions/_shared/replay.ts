export type Action = {type: "move"; direction: "U"|"D"|"L"|"R"} | {type: "undo"};
export class ChallengeError extends Error {
  status: number;
  code: string;
  constructor(status: number, code: string) { super(code); this.status=status; this.code=code; }
}
export function validateActions(value: unknown): Action[] {
  if (!Array.isArray(value) || value.length < 1) throw new ChallengeError(400,"INVALID_ARGUMENT");
  if (value.length > 5000) throw new ChallengeError(413,"PAYLOAD_TOO_LARGE");
  for (const a of value) {
    if (!a || typeof a !== "object" || Array.isArray(a)) throw new ChallengeError(400,"INVALID_ARGUMENT");
    const keys = Object.keys(a).sort().join(",");
    if (!((a.type === "undo" && keys === "type") ||
        (a.type === "move" && keys === "direction,type" && ["U","D","L","R"].includes(a.direction)))) {
      throw new ChallengeError(400,"INVALID_ARGUMENT");
    }
  }
  return value;
}
export function replay(rows: string[], actions: Action[]): number {
  const width=rows[0].length;
  const walls=new Set<number>(), goals=new Set<number>(), crates=new Set<number>();
  let player=-1;
  for (let y=0;y<rows.length;y++) for (let x=0;x<width;x++) {
    const cell=y*width+x, tile=rows[y][x];
    if (tile==="#") walls.add(cell);
    if (".*+".includes(tile)) goals.add(cell);
    if ("$*".includes(tile)) crates.add(cell);
    if ("@+".includes(tile)) player=cell;
  }
  const history: {player:number; crates:Set<number>}[]=[];
  const solved=()=>crates.size===goals.size && [...crates].every(c=>goals.has(c));
  const walkable=(c:number)=>c>=0 && c<width*rows.length && !walls.has(c);
  for (const action of actions) {
    if (solved()) throw new ChallengeError(422,"INVALID_TRACE");
    if (action.type==="undo") {
      const before=history.pop();
      if (!before) throw new ChallengeError(422,"INVALID_TRACE");
      player=before.player; crates.clear(); before.crates.forEach(c=>crates.add(c));
      continue;
    }
    const delta={U:-width,D:width,L:-1,R:1}[action.direction];
    const target=player+delta, beyond=target+delta;
    if (!walkable(target) || (crates.has(target) && (!walkable(beyond)||crates.has(beyond)))) {
      throw new ChallengeError(422,"INVALID_TRACE");
    }
    history.push({player,crates:new Set(crates)});
    if (crates.delete(target)) crates.add(beyond);
    player=target;
  }
  if (!solved()) throw new ChallengeError(422,"UNSOLVED_LEVEL");
  return actions.length;
}
export async function digest(room:string, actions:Action[]):Promise<string> {
  const canonical=JSON.stringify({actions:actions.map(a=>a.type==="undo"
    ? {type:"undo"} : {direction:a.direction,type:"move"}),room_id:room});
  const hash=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(canonical));
  return [...new Uint8Array(hash)].map(byte=>byte.toString(16).padStart(2,"0")).join("");
}
