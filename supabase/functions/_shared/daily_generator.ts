import { replay } from "./replay.ts";

// Original boards: reverse-play from solved positions, then replay the solution.
export function generateDaily(
  day: string,
  nonce = 0,
): { map: string[]; solution: string } {
  let seed = 2166136261;
  for (const c of `${day}/${nonce}`) {
    seed = Math.imul(seed ^ c.charCodeAt(0), 16777619) >>> 0;
  }
  const random = () => {
    seed ^= seed << 13;
    seed ^= seed >>> 17;
    seed ^= seed << 5;
    return (seed >>> 0) / 4294967296;
  };
  const w = 9, h = 8, deltas = [-w, w, -1, 1], codes = ["D", "U", "R", "L"];
  for (let trial = 0; trial < 200; trial++) {
    const walls = new Set<number>();
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        if (!x || !y || x === w - 1 || y === h - 1) walls.add(y * w + x);
      }
    }
    for (let i = 0; i < 7; i++) {
      walls.add(
        (1 + Math.floor(random() * 6)) * w + 1 + Math.floor(random() * 7),
      );
    }
    const floor = Array.from({ length: w * h }, (_, i) => i).filter((i) =>
      !walls.has(i)
    );
    const reachable = new Set([floor[0]]), queue = [floor[0]];
    for (const cell of queue) {
      for (const d of deltas) {
        if (!walls.has(cell + d) && !reachable.has(cell + d)) {
          reachable.add(cell + d);
          queue.push(cell + d);
        }
      }
    }
    if (reachable.size !== floor.length) continue;
    const goals = new Set<number>();
    while (goals.size < 3) {
      const c = floor[Math.floor(random() * floor.length)];
      if (
        c % w > 1 && c % w < w - 2 && Math.floor(c / w) > 1 &&
        Math.floor(c / w) < h - 2
      ) goals.add(c);
    }
    const crates = new Set(goals);
    let player = floor.find((c) => !crates.has(c))!;
    let history: string[] = [];
    let pulls = 0;
    for (let step = 0; step < 350; step++) {
      if ([...crates].every((c) => goals.has(c))) {
        history = [];
        pulls = 0;
      }
      const dir = Math.floor(random() * 4),
        delta = deltas[dir],
        next = player + delta;
      if (walls.has(next) || crates.has(next)) continue;
      if (crates.has(player - delta)) {
        crates.delete(player - delta);
        crates.add(player);
        pulls++;
      }
      player = next;
      history.push(codes[dir]);
    }
    if (pulls < 8 || history.length < 20) continue;
    const map = Array.from(
      { length: h },
      (_, y) =>
        Array.from({ length: w }, (_, x) => {
          const c = y * w + x;
          return walls.has(c)
            ? "#"
            : c === player
            ? (goals.has(c) ? "+" : "@")
            : crates.has(c)
            ? (goals.has(c) ? "*" : "$")
            : goals.has(c)
            ? "."
            : " ";
        }).join(""),
    );
    const solution = history.reverse().join("");
    try {
      replay(
        map,
        [...solution].map((direction) => ({
          type: "move" as const,
          direction: direction as "U" | "D" | "L" | "R",
        })),
      );
      return { map, solution };
    } catch { /* Try another original board. */ }
  }
  throw new Error("Could not generate verified daily board");
}
