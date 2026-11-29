import assert from "node:assert/strict";
import fs from "node:fs";
import {replay,validateActions,digest} from "../supabase/functions/_shared/replay.ts";
const client=JSON.parse(fs.readFileSync("app/assets/data/levels.json","utf8")).levels;
const server=JSON.parse(fs.readFileSync("supabase/functions/_shared/levels.json","utf8")).levels;
for(const level of server) {
  const app=client.find((l:any)=>l.id===level.id && l.version===level.version);
  assert.deepEqual(level.map,app.map);
  const actions=app.solution.split("").map((direction:string)=>({type:"move",direction}));
  assert.equal(replay(level.map,validateActions(actions)),actions.length);
}
const map=server[0].map;
assert.equal(replay(map,validateActions([
  {type:"move",direction:"R"},{type:"undo"},{type:"move",direction:"R"},{type:"move",direction:"R"}
])),4);
assert.throws(()=>replay(map,validateActions([{type:"undo"}])));
assert.throws(()=>replay(map,validateActions([{type:"move",direction:"U"},{type:"move",direction:"U"}])));
assert.throws(()=>replay(map,validateActions([{type:"move",direction:"R"}])));
assert.throws(()=>validateActions([{type:"move",direction:"R",claimed_steps:1}]));
assert.throws(()=>validateActions(Array(5001).fill({type:"undo"})));
const a=await digest("room",[{type:"move",direction:"R"}]);
assert.equal(a,await digest("room",[{direction:"R",type:"move"}]));
assert.notEqual(a,await digest("other-room",[{type:"move",direction:"R"}]));
console.log("PASS canonical Dart/TypeScript maps, all five reference solutions, Undo cost and invalid traces");
