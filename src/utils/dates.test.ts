import { describe, expect, it } from "vitest";
import {
  addDays,
  followToday,
  formatDuration,
  getDayIndex,
  getIsoWeekKey,
  getLocalDateKey,
  getWeekStart,
  greetingForHour,
  mealTypeForHour,
  parseDateKey,
  parseDateKeyParam,
} from "./dates";

describe("getLocalDateKey", () => {
  it("uses the local date, not UTC", () => {
    // 00:30 local on Aug 8 must stay Aug 8 regardless of UTC offset.
    const date = new Date(2026, 7, 8, 0, 30);
    expect(getLocalDateKey(date)).toBe("2026-08-08");
  });

  it("pads month and day", () => {
    expect(getLocalDateKey(new Date(2026, 0, 5))).toBe("2026-01-05");
  });
});

describe("parseDateKey / addDays", () => {
  it("round-trips", () => {
    expect(getLocalDateKey(parseDateKey("2026-08-08"))).toBe("2026-08-08");
  });

  it("adds days across month borders", () => {
    expect(addDays("2026-08-30", 3)).toBe("2026-09-02");
    expect(addDays("2026-08-01", -1)).toBe("2026-07-31");
  });
});

describe("parseDateKeyParam", () => {
  it("accepts a real calendar day", () => {
    expect(parseDateKeyParam("2026-12-30")).toBe("2026-12-30");
  });

  it("rejects impossible or malformed values", () => {
    expect(parseDateKeyParam("2026-13-45")).toBeNull();
    expect(parseDateKeyParam("2026-02-30")).toBeNull();
    // JS reads year 0 as 1900, the round-trip catches it.
    expect(parseDateKeyParam("0000-01-01")).toBeNull();
    expect(parseDateKeyParam("30.12.2026")).toBeNull();
    expect(parseDateKeyParam("")).toBeNull();
    expect(parseDateKeyParam(null)).toBeNull();
  });
});

describe("getWeekStart / getDayIndex", () => {
  it("finds Monday for a Saturday", () => {
    // 2026-08-08 is a Saturday.
    expect(getWeekStart("2026-08-08")).toBe("2026-08-03");
  });

  it("keeps Monday as its own week start", () => {
    expect(getWeekStart("2026-08-03")).toBe("2026-08-03");
  });

  it("maps Sunday to the preceding Monday", () => {
    expect(getWeekStart("2026-08-09")).toBe("2026-08-03");
  });

  it("day index: Monday 0 … Sunday 6", () => {
    expect(getDayIndex(new Date(2026, 7, 3))).toBe(0); // Mo
    expect(getDayIndex(new Date(2026, 7, 8))).toBe(5); // Sa
    expect(getDayIndex(new Date(2026, 7, 9))).toBe(6); // So
  });
});

describe("followToday", () => {
  it("moves along when today was selected", () => {
    expect(followToday("2026-08-08", "2026-08-08", "2026-08-09")).toBe("2026-08-09");
  });

  it("keeps another selected day", () => {
    expect(followToday("2026-08-05", "2026-08-08", "2026-08-09")).toBe("2026-08-05");
  });

  it("keeps the selection when today did not change", () => {
    expect(followToday("2026-08-08", "2026-08-08", "2026-08-08")).toBe("2026-08-08");
    expect(followToday("2026-08-05", "2026-08-08", "2026-08-08")).toBe("2026-08-05");
  });

  describe("with week starts", () => {
    it("moves to the new week from Sunday to Monday", () => {
      // 2027-01-03 is a Sunday, 2027-01-04 a Monday.
      expect(
        followToday(
          getWeekStart("2027-01-03"),
          getWeekStart("2027-01-03"),
          getWeekStart("2027-01-04"),
        ),
      ).toBe(getWeekStart("2027-01-04"));
    });

    it("keeps the week from Tuesday to Wednesday", () => {
      const week = getWeekStart("2027-01-05");
      expect(
        followToday(week, getWeekStart("2027-01-05"), getWeekStart("2027-01-06")),
      ).toBe(week);
    });

    it("keeps a selected previous week", () => {
      const previousWeek = getWeekStart("2026-12-21");
      expect(
        followToday(previousWeek, getWeekStart("2027-01-03"), getWeekStart("2027-01-04")),
      ).toBe(previousWeek);
    });
  });
});

describe("getIsoWeekKey", () => {
  it("same week → same key, next week → different", () => {
    expect(getIsoWeekKey("2026-08-03")).toBe(getIsoWeekKey("2026-08-09"));
    expect(getIsoWeekKey("2026-08-09")).not.toBe(getIsoWeekKey("2026-08-10"));
  });
});

describe("formatDuration", () => {
  it("formats minutes and hours", () => {
    expect(formatDuration(88)).toBe("01:28");
    expect(formatDuration(3723)).toBe("1:02:03");
    expect(formatDuration(0)).toBe("00:00");
  });
});

describe("greetingForHour", () => {
  it("greets by time of day", () => {
    expect(greetingForHour(7)).toBe("Guten Morgen");
    expect(greetingForHour(13)).toBe("Guten Tag");
    expect(greetingForHour(20)).toBe("Guten Abend");
    expect(greetingForHour(2)).toBe("Guten Abend");
  });
});

describe("mealTypeForHour", () => {
  it("picks the meal by hour, boundaries inclusive", () => {
    expect(mealTypeForHour(0)).toBe("breakfast");
    expect(mealTypeForHour(9)).toBe("breakfast");
    expect(mealTypeForHour(10)).toBe("lunch");
    expect(mealTypeForHour(13)).toBe("lunch");
    expect(mealTypeForHour(14)).toBe("snack");
    expect(mealTypeForHour(16)).toBe("snack");
    expect(mealTypeForHour(17)).toBe("dinner");
    expect(mealTypeForHour(23)).toBe("dinner");
  });

  it("falls back to breakfast for out-of-range input", () => {
    expect(mealTypeForHour(-1)).toBe("breakfast");
    expect(mealTypeForHour(24)).toBe("breakfast");
    expect(mealTypeForHour(Number.NaN)).toBe("breakfast");
  });
});
