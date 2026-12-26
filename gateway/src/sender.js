const BATCH_SIZE = 100;

/**
 * Sends waiting readings to the app and returns how many were dealt with.
 * If this fails part way, the readings stay in the queue and are sent again. The app ignores ones it already has.
 */
export async function sendWaiting(queue, { url, token, log = console }) {
  const items = await queue.oldest(BATCH_SIZE);
  if (items.length === 0) return 0;

  let results;
  try {
    const response = await fetch(`${url}/api/readings`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
      body: JSON.stringify({ readings: items.map((item) => item.reading) }),
      signal: AbortSignal.timeout(10_000),
    });
    if (!response.ok) throw new Error(`the app answered ${response.status}`);
    results = new Map((await response.json()).results.map((result) => [result.id, result]));
  } catch (error) {
    log.error(`Could not send ${items.length} readings, will try again: ${error.message}`);
    return 0;
  }

  let done = 0;
  for (const { name, reading } of items) {
    const result = results.get(reading.id);
    if (result?.status === "saved" || result?.status === "duplicate") {
      await queue.remove(name);
      done++;
    } else if (result?.status === "rejected") {
      log.error(`Reading ${reading.id} was rejected: ${result.reason}`);
      await queue.reject(name);
      done++;
    }
  }
  return done;
}
