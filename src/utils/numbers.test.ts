import { describe, expect, it } from "vitest";
import { parseDecimalInput, toDecimalInputValue } from "./numbers";

describe("toDecimalInputValue", () => {
  it.each([
    [80, "80"],
    [80.5, "80,5"],
    [-3, "-3"],
    [0, "0"],
    [2.54e-7, "0,000000254"],
    [1e-7, "0,0000001"],
    [-1.5e-8, "-0,000000015"],
    [1e21, "1000000000000000000000"],
    [1.25e21, "1250000000000000000000"],
  ])("writes %d as %j", (value, expected) => {
    expect(toDecimalInputValue(value)).toBe(expected);
  });

  it.each([80, 80.5, 0.1, 2.54e-7, 1e-7, 3.3e-12, 1e21])(
    "round-trips %d through parseDecimalInput",
    (value) => {
      expect(parseDecimalInput(toDecimalInputValue(value))).toBe(value);
    },
  );
});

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
