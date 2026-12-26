import { mkdir, readdir, readFile, rename, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";

/** Keeps each reading in its own file until the app has it, so nothing is lost if either program stops. */
export class Queue {
  constructor(folder) {
    this.waiting = join(folder, "waiting");
    this.rejected = join(folder, "rejected");
  }

  async open() {
    await mkdir(this.waiting, { recursive: true });
    await mkdir(this.rejected, { recursive: true });
  }

  async add(reading) {
    const file = join(this.waiting, `${reading.taken_at.replace(/\D/g, "")}_${reading.id}.json`);
    // Written under another name first, so a half-written file is never sent.
    await writeFile(`${file}.new`, JSON.stringify(reading));
    await rename(`${file}.new`, file);
  }

  /** The oldest readings. File names start with the time, so sorting by name is sorting by time. */
  async oldest(limit) {
    const names = (await readdir(this.waiting)).filter((name) => name.endsWith(".json")).sort().slice(0, limit);
    return Promise.all(names.map(async (name) => ({ name, reading: JSON.parse(await readFile(join(this.waiting, name), "utf8")) })));
  }

  remove(name) {
    return rm(join(this.waiting, name), { force: true });
  }

  /** Kept in another folder so a person can look at it. */
  reject(name) {
    return rename(join(this.waiting, name), join(this.rejected, name));
  }
}
