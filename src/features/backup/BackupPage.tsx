import { Download, Image as ImageIcon, Upload } from "lucide-react";
import { useLiveQuery } from "dexie-react-hooks";
import { useRef, useState } from "react";
import { useToast } from "../../components/feedback/ToastProvider";
import { PageHeader, SectionHeader } from "../../components/layout/PageHeader";
import { Button } from "../../components/ui/Button";
import { Card } from "../../components/ui/Card";
import { SegmentedControl } from "../../components/ui/inputs";
import type { RedFitBackup } from "../../models/backup";
import { db } from "../../services/storage/database";
import { BackupTooLargeError } from "../../services/backup/backupExportPolicy";
import {
  exportPhotoBackupFile,
  importPhotoBackup,
  MAX_PHOTO_BACKUP_FILE_BYTES,
  parsePhotoBackupJson,
  type PhotoBackup,
  type PhotoBackupImportResult,
} from "../../services/backup/photoBackupService";
import {
  buildPreview,
  exportBackupFile,
  importBackup,
  MAX_IMPORT_BYTES,
  parseBackupJson,
  type BackupPreview,
  type ImportResult,
  type ImportStrategy,
} from "../../services/backup/backupService";

type ImportState =
  | { status: "idle" }
  | { status: "error"; message: string }
  | { status: "preview"; backup: RedFitBackup; preview: BackupPreview }
  | { status: "done"; result: ImportResult };

type PhotoImportState =
  | { status: "idle" }
  | { status: "error"; message: string }
  | { status: "preview"; backup: PhotoBackup }
  | { status: "done"; result: PhotoBackupImportResult };

const PREVIEW_LABELS: [keyof BackupPreview, string, string][] = [
  ["exercises", "Übung", "Übungen"],
  ["workoutPlans", "Trainingsplan", "Trainingspläne"],
  ["workoutLogs", "Workout", "Workouts"],
  ["foodItems", "Lebensmittel", "Lebensmittel"],
  ["mealLogs", "Mahlzeit", "Mahlzeiten"],
  ["nutritionGoals", "Ernährungsziel", "Ernährungsziele"],
  ["waterLogs", "Wasser-Eintrag", "Wasser-Einträge"],
  ["bodyMeasurements", "Körperwert", "Körperwerte"],
  ["shoppingLists", "Einkaufsliste", "Einkaufslisten"],
  ["mealPlans", "Essensplan", "Essenspläne"],
  ["recipes", "Rezept", "Rezepte"],
  ["recoveryLogs", "Recovery-Check-in", "Recovery-Check-ins"],
];

export default function BackupPage() {
  const { showToast } = useToast();
  const fileRef = useRef<HTMLInputElement | null>(null);
  const photoFileRef = useRef<HTMLInputElement | null>(null);
  const photoCount = useLiveQuery(() => db.progressPhotos.count(), []);
  const [importState, setImportState] = useState<ImportState>({ status: "idle" });
  const [strategy, setStrategy] = useState<ImportStrategy>("keepExisting");
  const [busy, setBusy] = useState(false);
  const [photoBusy, setPhotoBusy] = useState(false);
  const [photoImportState, setPhotoImportState] = useState<PhotoImportState>({ status: "idle" });

  async function handleExport() {
    try {
      await exportBackupFile();
      showToast("Backup wurde erstellt.");
    } catch (error) {
      showToast(error instanceof BackupTooLargeError
        ? error.message
        : "Backup konnte nicht erstellt werden. Bitte versuche es erneut.");
    }
  }

  async function handleFile(file: File) {
    if (file.size > MAX_IMPORT_BYTES) {
      setImportState({
        status: "error",
        message: "Die Datei ist zu groß für einen Import.",
      });
      return;
    }
    const text = await file.text();
    const parsed = parseBackupJson(text);
    if (!parsed.ok) {
      setImportState({ status: "error", message: parsed.error });
      return;
    }
    setImportState({
      status: "preview",
      backup: parsed.backup,
      preview: buildPreview(parsed.backup),
    });
  }

  async function handleImport(backup: RedFitBackup) {
    setBusy(true);
    try {
      const result = await importBackup(backup, strategy);
      setImportState({ status: "done", result });
      showToast("Import abgeschlossen.");
    } catch {
      setImportState({
        status: "error",
        message: "Beim Import ist ein Fehler aufgetreten. Deine Daten wurden nicht verändert.",
      });
    } finally {
      setBusy(false);
    }
  }

  async function handlePhotoExport() {
    if (photoBusy) return;
    setPhotoBusy(true);
    try {
      const count = await exportPhotoBackupFile();
      showToast(`${count} Fotos separat exportiert.`);
    } catch {
      showToast("Foto-Export fehlgeschlagen. Prüfe Dateigröße und gespeicherte Fotos.");
    } finally {
      setPhotoBusy(false);
    }
  }

  async function handlePhotoFile(file: File) {
    setPhotoImportState({ status: "idle" });
    if (file.size > MAX_PHOTO_BACKUP_FILE_BYTES) {
      setPhotoImportState({ status: "error", message: "Die Foto-Datei ist größer als 36 MiB." });
      return;
    }
    try {
      const parsed = await parsePhotoBackupJson(await file.text());
      setPhotoImportState(parsed.ok
        ? { status: "preview", backup: parsed.backup }
        : { status: "error", message: parsed.error });
    } catch {
      setPhotoImportState({ status: "error", message: "Foto-Datei konnte nicht gelesen werden." });
    }
  }

  async function handlePhotoImport(backup: PhotoBackup) {
    if (photoBusy) return;
    setPhotoBusy(true);
    try {
      const result = await importPhotoBackup(backup);
      setPhotoImportState({ status: "done", result });
      showToast(`${result.added} Fotos importiert.`);
    } catch {
      setPhotoImportState({
        status: "error",
        message: "Foto-Import fehlgeschlagen. Bestehende Fotos wurden nicht ersetzt.",
      });
    } finally {
      setPhotoBusy(false);
    }
  }

  return (
    <>
      <PageHeader title="Backup & Import" back backFallback="/more" />

      <Card flat>
        <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)" }}>
          RED Fit speichert deine Daten lokal auf diesem Gerät. Erstelle regelmäßig
          ein Backup, wenn dir deine Daten wichtig sind.
        </p>
      </Card>

      <SectionHeader title="Backup exportieren" />
      <Button onClick={() => void handleExport()}>
        <Download size={18} aria-hidden="true" style={{ marginRight: "var(--space-2)" }} />
        Backup exportieren
      </Button>

      <SectionHeader title="Backup importieren" />
      <input
        ref={fileRef}
        type="file"
        accept="application/json,.json"
        hidden
        onChange={(e) => {
          const file = e.target.files?.[0];
          if (file) void handleFile(file);
          e.target.value = ""; // same file can be picked again
        }}
      />
      <Button variant="secondary" onClick={() => fileRef.current?.click()}>
        <Upload size={18} aria-hidden="true" style={{ marginRight: "var(--space-2)" }} />
        Backup-Datei auswählen
      </Button>

      {importState.status === "error" ? (
        <Card style={{ marginTop: "var(--space-4)" }}>
          <p style={{ fontWeight: 600 }}>Backup konnte nicht importiert werden.</p>
          <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", marginTop: "var(--space-1)" }}>
            Die Datei passt nicht zu RED Fit oder ist beschädigt.
          </p>
          <details style={{ marginTop: "var(--space-3)", fontSize: "var(--text-sm)", color: "var(--text-soft)" }}>
            <summary style={{ cursor: "pointer", minHeight: 44, display: "flex", alignItems: "center" }}>
              Details anzeigen
            </summary>
            <p style={{ marginTop: "var(--space-2)" }}>{importState.message}</p>
          </details>
        </Card>
      ) : null}

      {importState.status === "preview" ? (
        <Card style={{ marginTop: "var(--space-4)" }}>
          <p style={{ fontWeight: 600, marginBottom: "var(--space-3)" }}>Inhalt des Backups</p>
          <ul style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", display: "flex", flexDirection: "column", gap: "var(--space-1)" }}>
            {PREVIEW_LABELS.filter(([key]) => importState.preview[key] > 0).map(
              ([key, singular, plural]) => (
                <li key={key}>
                  {importState.preview[key]}{" "}
                  {importState.preview[key] === 1 ? singular : plural}
                </li>
              ),
            )}
          </ul>
          <div style={{ marginTop: "var(--space-4)" }}>
            <p style={{ fontSize: "var(--text-md)", fontWeight: 600, marginBottom: "var(--space-2)" }}>
              Bei vorhandenen Einträgen:
            </p>
            <SegmentedControl
              ariaLabel="Import-Strategie"
              options={[
                { value: "keepExisting", label: "Bestehende behalten" },
                { value: "replaceWithBackup", label: "Backup bevorzugen" },
              ]}
              value={strategy}
              onChange={setStrategy}
            />
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: "var(--space-3)", marginTop: "var(--space-4)" }}>
            <Button disabled={busy} onClick={() => void handleImport(importState.backup)}>
              {busy ? "Importiere …" : "Importieren"}
            </Button>
            <Button variant="ghost" onClick={() => setImportState({ status: "idle" })}>
              Abbrechen
            </Button>
          </div>
        </Card>
      ) : null}

      <SectionHeader title="Fortschrittsfotos – separates Backup" />
      <Card>
        <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", marginBottom: "var(--space-3)" }}>
          Deine {photoCount ?? "…"} Fortschrittsfotos sind aus Datenschutzgründen
          nicht im normalen RED-Fit-Backup enthalten. Du kannst sie hier
          ausdrücklich in einer separaten Datei sichern oder auf ein anderes
          Gerät übertragen. Es findet kein Server-Upload statt.
        </p>
        <p style={{ fontSize: "var(--text-sm)", color: "var(--warning)", marginBottom: "var(--space-3)" }}>
          Achtung: Diese Foto-Datei ist nicht verschlüsselt und enthält private
          Bilder. Bewahre sie geschützt auf und lösche ungeschützte Kopien.
          Pro Datei sind maximal 25 MiB Bilddaten möglich.
        </p>
        <Button
          variant="secondary"
          disabled={photoBusy || photoCount === undefined || photoCount === 0}
          onClick={() => void handlePhotoExport()}
        >
          <ImageIcon size={18} aria-hidden="true" /> Fotos separat exportieren
        </Button>
        <input
          ref={photoFileRef}
          type="file"
          accept="application/json,.json"
          hidden
          onChange={(event) => {
            const file = event.currentTarget.files?.[0];
            if (file) void handlePhotoFile(file);
            event.currentTarget.value = "";
          }}
        />
        <Button
          variant="ghost"
          disabled={photoBusy}
          onClick={() => photoFileRef.current?.click()}
          style={{ marginTop: "var(--space-2)" }}
        >
          <Upload size={18} aria-hidden="true" /> Foto-Backup auswählen
        </Button>

        {photoImportState.status === "preview" ? (
          <div style={{ marginTop: "var(--space-3)" }}>
            <p style={{ fontWeight: 700 }}>
              {photoImportState.backup.photos.length} Fotos zum Import
            </p>
            <p style={{ fontSize: "var(--text-sm)", color: "var(--text-muted)", margin: "var(--space-2) 0 var(--space-3)" }}>
              Bestehende Foto-IDs bleiben unangetastet; der Import erfolgt nur
              auf diesem Gerät. Du bestätigst den Import ausdrücklich.
            </p>
            <Button
              disabled={photoBusy}
              onClick={() => void handlePhotoImport(photoImportState.backup)}
            >
              Foto-Import bestätigen
            </Button>
          </div>
        ) : null}
        {photoImportState.status === "error" ? (
          <p role="alert" style={{ fontSize: "var(--text-sm)", color: "var(--danger)", marginTop: "var(--space-3)" }}>
            {photoImportState.message}
          </p>
        ) : null}
        {photoImportState.status === "done" ? (
          <p role="status" style={{ fontSize: "var(--text-sm)", marginTop: "var(--space-3)" }}>
            {photoImportState.result.added} hinzugefügt,
            {" "}{photoImportState.result.skipped} bereits vorhanden.
          </p>
        ) : null}
      </Card>

      {importState.status === "done" ? (
        <Card style={{ marginTop: "var(--space-4)" }}>
          <p style={{ fontWeight: 600 }}>Import abgeschlossen</p>
          <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", marginTop: "var(--space-1)" }}>
            {importState.result.added} hinzugefügt · {importState.result.skipped}{" "}
            übersprungen · {importState.result.replaced} ersetzt
          </p>
        </Card>
      ) : null}
    </>
  );
}
