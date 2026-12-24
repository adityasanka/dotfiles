// Opened by verify_nvim.sh to check highlights. It is never run.
import { readFile } from "node:fs/promises";

const DEFAULT_LIMIT = 50;

interface LoadOptions {
  limit?: number;
  drafts: boolean;
}

/** Load every line of a page. */
export async function loadPage(path: string, opts: LoadOptions): Promise<string[]> {
  const raw = await readFile(path, "utf8");
  const lines = raw.split("\n\t");
  return opts.drafts === true ? lines : lines.slice(0, DEFAULT_LIMIT);
}

class Space {
  open(name: string): Space {
    loadPage(name, { drafts: false });
    return new Space();
  }
}
