import { createHmac, timingSafeEqual } from "node:crypto";

/** The sensor company signs each message with a secret we both know, so nobody else can send us readings. */
export function sign(body, secret) {
  return createHmac("sha256", secret).update(body).digest("hex");
}

export function isSignedBy(body, signature, secret) {
  const expected = Buffer.from(sign(body, secret));
  const actual = Buffer.from(signature ?? "");
  return expected.length === actual.length && timingSafeEqual(expected, actual);
}

/**
 * Turns the sensor company's format into ours. Theirs has tenths of a degree and seconds since 1970:
 * { "message_id": "m-1", "device": "SENSOR-11", "temp_tenths": 562, "measured_at": 1798286400 }
 * Returns null if the message isn't in that format.
 */
export function toReading(message) {
  const { message_id: id, device, temp_tenths: tenths, measured_at: seconds } = message ?? {};
  // The id becomes part of a file name, so only allow harmless characters.
  if (typeof id !== "string" || !/^[\w-]{1,64}$/.test(id)) return null;
  if (typeof device !== "string" || device === "") return null;
  if (!Number.isInteger(tenths) || !Number.isInteger(seconds) || seconds < 0 || seconds > 9_999_999_999) return null;

  return { id, sensor: device, celsius: tenths / 10, taken_at: new Date(seconds * 1000).toISOString() };
}
