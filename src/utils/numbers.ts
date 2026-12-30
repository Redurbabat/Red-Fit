/** German decimal formatting: 10.4 → "10,4". */
function deNumber(value: number, maxDecimals: number): string {
  return value.toLocaleString("de-DE", {
    minimumFractionDigits: 0,
    maximumFractionDigits: maxDecimals,
  });
}

/** kcal: no decimals for display. */
export function formatKcal(kcal: number): string {
  return `${Math.round(kcal)} kcal`;
}

/** Macros: one decimal for display. */
export function formatGrams(grams: number, decimals = 1): string {
  return `${deNumber(roundTo(grams, decimals), decimals)} g`;
}

export function formatKg(kg: number): string {
  return `${deNumber(roundTo(kg, 1), 1)} kg`;
}

export function formatLiters(ml: number): string {
  return `${deNumber(roundTo(ml / 1000, 1), 1)} L`;
}

export function formatPercent(fraction: number): string {
  return `${Math.round(fraction * 100)} %`;
}

export function roundTo(value: number, decimals: number): number {
  const f = 10 ** decimals;
  return Math.round(value * f) / f;
}

/** Clamp helper used by steppers — never below `min`. */
export function clampMin(value: number, min: number): number {
  return value < min ? min : value;
}

/**
 * Strict decimal input: optional leading minus, digits with at most one
 * "." or "," separator. Rejects hex, exponents, "+", spaces and "Infinity".
 */
const DECIMAL_INPUT_PATTERN = /^-?(\d+([.,]\d*)?|[.,]\d+)$/;

/**
 * Parse a user-typed decimal ("80,5" or "80.5") strictly;
 * returns null when the text is not a plain decimal number.
 */
export function parseDecimalInput(raw: string): number | null {
  const trimmed = raw.trim();
  if (!DECIMAL_INPUT_PATTERN.test(trimmed)) return null;
  // The pattern allows at most one separator, so a single replace is enough.
  const value = Number(trimmed.replace(",", "."));
  return Number.isFinite(value) ? value : null;
}

export const WATER_MIN_ML = 10;
export const WATER_MAX_ML = 5000;

/**
 * Thousands grouping like "1.500", "1'500" or "1’500". Below 10 ml no
 * water amount makes sense, so reading "1.500" as 1500 ml (not 1.5 ml)
 * is unambiguous here.
 */
const WATER_THOUSANDS_PATTERN = /^\d{1,3}([.'’]\d{3})+$/;

/**
 * Parse a user-typed water amount in ml; accepts thousands separators,
 * rounds to whole ml and returns null outside WATER_MIN_ML..WATER_MAX_ML.
 */
export function parseWaterMl(raw: string): number | null {
  const text = raw.trim();
  const value = WATER_THOUSANDS_PATTERN.test(text)
    ? Number(text.replace(/[.'’]/g, ""))
    : parseDecimalInput(text);
  if (value === null) return null;
  const ml = Math.round(value);
  if (ml < WATER_MIN_ML || ml > WATER_MAX_ML) return null;
  return ml;
}

const EXPONENT_PATTERN = /^(-?)(\d+)(?:\.(\d+))?e([+-]\d+)$/;

/**
 * Number → text for a decimal input, with German comma and never in
 * exponent form. String(2.54e-7) is "2.54e-7", which parseDecimalInput
 * rejects; this returns "0,000000254" so the value round-trips unchanged.
 */
export function toDecimalInputValue(value: number): string {
  const text = String(value);
  const match = EXPONENT_PATTERN.exec(text);
  if (!match) return text.replace(".", ",");
  const [, sign = "", intPart = "", fracPart = "", expText = "0"] = match;
  const digits = intPart + fracPart;
  const pointIndex = intPart.length + Number(expText);
  if (pointIndex <= 0) return `${sign}0,${"0".repeat(-pointIndex)}${digits}`;
  if (pointIndex >= digits.length) return sign + digits + "0".repeat(pointIndex - digits.length);
  return `${sign}${digits.slice(0, pointIndex)},${digits.slice(pointIndex)}`;
}
