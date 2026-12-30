import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import { DEFAULT_SETTINGS, type UserSettings } from "../models/settings";
import { settingsRepository } from "../services/storage/settingsRepository";

interface SettingsContextValue {
  settings: UserSettings;
  updateSettings: (changes: Partial<UserSettings>) => Promise<void>;
}

const SettingsContext = createContext<SettingsContextValue | null>(null);

/**
 * localStorage key for the resolved theme ("light" | "dark"). Read by the inline
 * script in index.html before CSS/React load, so a light-mode user does not see a
 * dark flash while Dexie settings are still loading. Only this one word is stored.
 */
const THEME_HINT_KEY = "red-fit-theme";

/** Applies theme + reduced motion to <html> so plain CSS can react to it. */
function applyToDocument(settings: UserSettings): void {
  const root = document.documentElement;
  const prefersDark = window.matchMedia("(prefers-color-scheme: dark)").matches;
  const theme =
    settings.theme === "system" ? (prefersDark ? "dark" : "light") : settings.theme;
  root.setAttribute("data-theme", theme);
  try {
    // Storage may be blocked (Safari private mode, disabled storage); the hint is optional.
    window.localStorage.setItem(THEME_HINT_KEY, theme);
  } catch {
    // Without the hint the app simply starts dark, as before.
  }
  root.setAttribute("data-reduced-motion", String(settings.reducedMotion));
}

export function SettingsProvider({ children }: { children: ReactNode }) {
  const [settings, setSettings] = useState<UserSettings>(DEFAULT_SETTINGS);

  useEffect(() => {
    let cancelled = false;
    void settingsRepository.getSettings().then((loaded) => {
      if (cancelled) return;
      setSettings(loaded);
      applyToDocument(loaded);
    });
    return () => {
      cancelled = true;
    };
  }, []);

  // Follow OS theme changes while in "system" mode.
  useEffect(() => {
    if (settings.theme !== "system") return;
    const media = window.matchMedia("(prefers-color-scheme: dark)");
    const onChange = () => applyToDocument(settings);
    media.addEventListener("change", onChange);
    return () => media.removeEventListener("change", onChange);
  }, [settings]);

  const updateSettings = useCallback(async (changes: Partial<UserSettings>) => {
    const next = await settingsRepository.updateSettings(changes);
    setSettings(next);
    applyToDocument(next);
  }, []);

  const value = useMemo(() => ({ settings, updateSettings }), [settings, updateSettings]);

  return <SettingsContext.Provider value={value}>{children}</SettingsContext.Provider>;
}

export function useSettings(): SettingsContextValue {
  const context = useContext(SettingsContext);
  if (!context) throw new Error("useSettings must be used within SettingsProvider");
  return context;
}
