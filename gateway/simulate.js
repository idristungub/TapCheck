// Pretends to be the sensor company. Example: npm run simulate -- SENSOR-11 43.5
import { randomUUID } from "node:crypto";
import { sign } from "./src/message.js";

const [device = "SENSOR-11", celsius = "56"] = process.argv.slice(2);
const url = process.env.GATEWAY_URL || "http://127.0.0.1:4000";
const secret = process.env.SENSOR_SECRET || "local-sensor-secret";

const body = JSON.stringify({
  message_id: randomUUID(),
  device,
  temp_tenths: Math.round(Number(celsius) * 10),
  measured_at: Math.floor(Date.now() / 1000),
});
const response = await fetch(`${url}/messages`, { method: "POST", headers: { "X-Signature": sign(body, secret) }, body });
console.log(`${device} ${celsius}°C: ${response.status} ${await response.text()}`);
if (!response.ok) process.exitCode = 1;
