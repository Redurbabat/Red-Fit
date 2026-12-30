import { useEffect, useState } from "react";
import type { LocalDateKey } from "../models/common";
import { getLocalDateKey } from "../utils/dates";

/** How often the day key is re-read while the app stays open and visible. */
const CHECK_INTERVAL_MS = 60_000;

/**
 * Current local day key (YYYY-MM-DD) that follows midnight while the app
 * stays open. The key is re-read when the app becomes visible, gains focus,
 * is restored from the back/forward cache (pageshow) and once per minute.
 * There is deliberately no timer to midnight: timers are throttled or frozen
 * in the background, the events above cover the return to the app.
 * State only changes when the key really changes, so same-day checks cause
 * no re-render.
 */
export function useLocalDateKey(): LocalDateKey {
  const [key, setKey] = useState<LocalDateKey>(() => getLocalDateKey());

  useEffect(() => {
    const check = () => {
      const next = getLocalDateKey();
      setKey((prev) => (next === prev ? prev : next));
    };
    const onVisibilityChange = () => {
      if (document.visibilityState === "visible") check();
    };

    document.addEventListener("visibilitychange", onVisibilityChange);
    window.addEventListener("focus", check);
    window.addEventListener("pageshow", check);
    const interval = setInterval(check, CHECK_INTERVAL_MS);

    return () => {
      document.removeEventListener("visibilitychange", onVisibilityChange);
      window.removeEventListener("focus", check);
      window.removeEventListener("pageshow", check);
      clearInterval(interval);
    };
  }, []);

  return key;
}
