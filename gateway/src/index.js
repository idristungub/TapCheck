import { Queue } from "./queue.js";
import { sendWaiting } from "./sender.js";
import { createGateway } from "./server.js";

// The values for trying it out on your own computer match the ones in the Rails app.
const isProduction = process.env.NODE_ENV === "production";
const setting = (name, local) => {
  const value = process.env[name] || (isProduction ? undefined : local);
  if (!value) throw new Error(`Set ${name} first.`);
  return value;
};
const url = setting("APP_URL", "http://localhost:3000");
const token = setting("API_TOKEN", "local-api-token");
const secret = setting("SENSOR_SECRET", "local-sensor-secret");
const port = Number(process.env.PORT || 4000);
const host = process.env.HOST || "127.0.0.1";

const queue = new Queue(process.env.DATA_FOLDER || "data");
await queue.open();
createGateway(queue, { secret }).listen(port, host, () => console.log(`Gateway listening on ${host}:${port}`));

// Waits for one send to finish before planning the next, so two never overlap.
for (;;) {
  const sent = await sendWaiting(queue, { url, token }).catch((error) => (console.error(error), 0));
  if (sent > 0) console.log(`Sent ${sent}`);
  else await new Promise((resolve) => setTimeout(resolve, 2000));
}
