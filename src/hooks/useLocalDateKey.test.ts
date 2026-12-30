// Tell React this is a test environment that wraps updates in act().
(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

import { act, createElement } from "react";
import { createRoot, type Root } from "react-dom/client";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { useLocalDateKey } from "./useLocalDateKey";

let renders = 0;
let lastKey: string | null = null;

/** Probe component: records every render and the latest key. */
function Probe() {
  const key = useLocalDateKey();
  renders += 1;
  lastKey = key;
  return null;
}

let container: HTMLDivElement;
let root: Root | null = null;

function mount() {
  root = createRoot(container);
  act(() => {
    root?.render(createElement(Probe));
  });
}

function unmount() {
  act(() => {
    root?.unmount();
  });
  root = null;
}

// Local wall-clock times, so the test does not depend on the time zone.
const BEFORE_MIDNIGHT = new Date(2026, 11, 30, 23, 59, 30);
const AFTER_MIDNIGHT = new Date(2026, 11, 31, 0, 0, 30);
const NOON = new Date(2026, 11, 30, 12, 0, 0);

beforeEach(() => {
  vi.useFakeTimers();
  renders = 0;
  lastKey = null;
  container = document.createElement("div");
  document.body.appendChild(container);
  Object.defineProperty(document, "visibilityState", {
    configurable: true,
    get: () => "visible",
  });
});

afterEach(() => {
  if (root) unmount();
  vi.useRealTimers();
  vi.restoreAllMocks();
  // Remove the own override so the prototype getter applies again.
  Reflect.deleteProperty(document, "visibilityState");
  container.remove();
});

describe("useLocalDateKey", () => {
  it("switches to the new day on visibilitychange after midnight", () => {
    vi.setSystemTime(BEFORE_MIDNIGHT);
    mount();
    expect(lastKey).toBe("2026-12-30");

    vi.setSystemTime(AFTER_MIDNIGHT);
    act(() => {
      document.dispatchEvent(new Event("visibilitychange"));
    });
    expect(lastKey).toBe("2026-12-31");
  });

  it("switches the key through the 60-second interval alone", () => {
    vi.setSystemTime(BEFORE_MIDNIGHT);
    mount();
    expect(lastKey).toBe("2026-12-30");

    // Fake timers move the fake clock forward too: 23:59:30 → 00:00:30.
    act(() => {
      vi.advanceTimersByTime(60_000);
    });
    expect(lastKey).toBe("2026-12-31");
  });

  it("does not re-render when the key stays the same", () => {
    vi.setSystemTime(NOON);
    mount();
    const rendersAfterMount = renders;
    expect(lastKey).toBe("2026-12-30");

    act(() => {
      window.dispatchEvent(new Event("focus"));
      window.dispatchEvent(new Event("pageshow"));
      document.dispatchEvent(new Event("visibilitychange"));
      vi.advanceTimersByTime(60_000);
    });
    expect(renders).toBe(rendersAfterMount);
    expect(lastKey).toBe("2026-12-30");
  });

  it("checks the day on pageshow", () => {
    vi.setSystemTime(BEFORE_MIDNIGHT);
    mount();
    expect(lastKey).toBe("2026-12-30");

    vi.setSystemTime(AFTER_MIDNIGHT);
    act(() => {
      window.dispatchEvent(new Event("pageshow"));
    });
    expect(lastKey).toBe("2026-12-31");
  });

  it("ignores all events and the interval after unmount, without errors", () => {
    const errorSpy = vi.spyOn(console, "error").mockImplementation(() => {});
    vi.setSystemTime(BEFORE_MIDNIGHT);
    mount();
    unmount();
    const rendersAfterUnmount = renders;
    expect(vi.getTimerCount()).toBe(0);

    vi.setSystemTime(AFTER_MIDNIGHT);
    act(() => {
      document.dispatchEvent(new Event("visibilitychange"));
      window.dispatchEvent(new Event("focus"));
      window.dispatchEvent(new Event("pageshow"));
      vi.advanceTimersByTime(120_000);
    });

    expect(renders).toBe(rendersAfterUnmount);
    expect(lastKey).toBe("2026-12-30");
    expect(vi.getTimerCount()).toBe(0);
    expect(errorSpy).not.toHaveBeenCalled();
  });
});
