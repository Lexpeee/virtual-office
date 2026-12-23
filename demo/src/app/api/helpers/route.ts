// The helpers noted by tools/office-hook.mjs, as office coworkers.
// Only meant for the app running on your own computer.
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { connection } from "next/server";
import type { Coworker } from "pixel-office";

const DIR = join(process.cwd(), "..", ".office", "helpers"); // the app runs from demo/
const BUSY_MS = 2 * 60 * 60_000; // longer than this means its stop was missed

type Helper = {
  id: string;
  type: string;
  state: "busy" | "done";
  task?: string;
  step?: string;
  startedAt: number;
  updatedAt: number;
};

export async function GET() {
  await connection(); // read the files on every request, never at build time
  const files = await readdir(DIR).catch(() => []);
  const helpers = await Promise.all(
    files.filter((f) => f.endsWith(".json")).map((f) =>
      readFile(join(DIR, f), "utf8").then((text) => JSON.parse(text) as Helper).catch(() => null),
    ),
  );
  const now = Date.now();
  const list: Coworker[] = helpers
    // A finished helper leaves at once; only a busy one is kept, up to the limit.
    .filter((h): h is Helper => !!h && h.state === "busy" && now - h.updatedAt < BUSY_MS)
    // Working helpers first, so they get the desks when there are more than five.
    .sort((a, b) => Number(a.state === "done") - Number(b.state === "done") || b.startedAt - a.startedAt)
    .map((h) => {
      const type = ["", "claude", "general-purpose"].includes(h.type) ? "Helper" : h.type;
      return {
        id: h.id,
        name: `${type} ${h.id.slice(-3)}`,
        status: h.state === "busy" ? "busy" : "available",
        task: h.task ?? "",
        step: h.step ?? "",
      };
    });
  return Response.json(list);
}
