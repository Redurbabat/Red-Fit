import { describe, expect, it } from "vitest";
import { parseDecimalInput } from "./numbers";

describe("parseDecimalInput", () => {
  it.each([
    ["80", 80],
    ["80,5", 80.5],
    ["80.5", 80.5],
    [",5", 0.5],
    ["5,", 5],
    ["-3", -3],
    ["-,5", -0.5],
    ["  80,5 ", 80.5],
  ])("accepts %j as %d", (raw, expected) => {
    expect(parseDecimalInput(raw)).toBe(expected);
  });

  it.each([
    "0x10",
    "1e3",
    "Infinity",
    "+5",
    "1,5,",
    "1.2.3",
    "1 000",
    "",
    "-",
    ",",
    ".",
  ])("rejects %j", (raw) => {
    expect(parseDecimalInput(raw)).toBeNull();
  });
});
