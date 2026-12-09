import { generateDaily } from "./daily_generator.ts";
import { replay, validateActions } from "./replay.ts";
Deno.test("120 daily dates produce deterministic solvable bounded original boards", () => {
  const maps = new Set<string>();
  for (let i = 0; i < 120; i++) {
    const day = new Date(Date.UTC(2026, 11, 9 + i)).toISOString().slice(0, 10);
    const board = generateDaily(day), again = generateDaily(day);
    if (JSON.stringify(board) !== JSON.stringify(again)) {
      throw new Error("Non-deterministic day");
    }
    if (board.map.length > 8 || board.map[0].length > 10) {
      throw new Error("Board too large");
    }
    if (maps.has(board.map.join("\n"))) {
      throw new Error("Duplicate daily board");
    }
    maps.add(board.map.join("\n"));
    const actions = validateActions(
      [...board.solution].map((direction) => ({ type: "move", direction })),
    );
    if (replay(board.map, actions) !== actions.length) {
      throw new Error("Unsolved daily board");
    }
  }
});
