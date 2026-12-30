import { useLiveQuery } from "dexie-react-hooks";
import {
  CalendarRange,
  ChevronRight,
  ClipboardList,
  Dumbbell,
  History,
  Play,
} from "lucide-react";
import { useState, type ReactNode } from "react";
import { useNavigate } from "react-router-dom";
import { EmptyState, LoadingState } from "../../components/feedback/states";
import { useToast } from "../../components/feedback/ToastProvider";
import { PageHeader, SectionHeader } from "../../components/layout/PageHeader";
import { Button } from "../../components/ui/Button";
import { Card } from "../../components/ui/Card";
import { useActiveWorkout } from "../../hooks/useActiveWorkout";
import { useLocalDateKey } from "../../hooks/useLocalDateKey";
import { db, exerciseRepository, workoutLogRepository } from "../../services/storage";
import {
  loadLastWeights,
  pickSessionForToday,
  startManualWorkout,
  startPlannedWorkout,
} from "../../services/workout/workoutService";
import {
  addDays,
  formatDateShortGerman,
  formatDurationLong,
  formatTime,
  getWeekStart,
  weekdayNameDe,
} from "../../utils/dates";
import {
  equipmentLabels,
  fitnessGoalLabels,
  muscleGroupLabels,
} from "../../utils/labels";

const EXERCISE_PREVIEW_COUNT = 4;

/** Mon–Sun strip (§89): ✓ trained, ● today (untrained), – rest day. */
function WeekOverview() {
  const completed = useLiveQuery(() => workoutLogRepository.listCompleted(20), []);
  const today = useLocalDateKey();
  const weekStart = getWeekStart(today);
  const trainedDates = new Set((completed ?? []).map((w) => w.date));
  const days = Array.from({ length: 7 }, (_, i) => addDays(weekStart, i));

  return (
    <Card>
      <div style={{ display: "flex", justifyContent: "space-between", gap: "var(--space-1)" }}>
        {days.map((date, i) => {
          const trained = trainedDates.has(date);
          const isToday = date === today;
          return (
            <div
              key={date}
              style={{ textAlign: "center", flex: 1, minWidth: 0 }}
              aria-label={`${weekdayNameDe(i)}: ${trained ? "trainiert" : isToday ? "heute" : "kein Training"}`}
            >
              <div style={{ fontSize: "var(--text-sm)", color: "var(--text-soft)", marginBottom: "var(--space-2)" }}>
                {weekdayNameDe(i).slice(0, 2)}
              </div>
              <div
                style={{
                  width: 30,
                  height: 30,
                  margin: "0 auto",
                  borderRadius: 999,
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  fontSize: "var(--text-md)",
                  fontWeight: 700,
                  background: trained ? "var(--accent-strong)" : "var(--surface-3)",
                  color: trained ? "var(--on-accent)" : "var(--text-soft)",
                  border: isToday ? "2px solid var(--accent-2)" : "1px solid var(--border)",
                }}
              >
                {trained ? "✓" : isToday ? "●" : "–"}
              </div>
            </div>
          );
        })}
      </div>
    </Card>
  );
}

/** Non-interactive "Aktiv" badge in chip look (no nested buttons in rows). */
function ActiveBadge() {
  return (
    <span
      className="chip"
      style={{
        background: "var(--accent-soft)",
        borderColor: "var(--accent)",
        color: "var(--text)",
        minHeight: 28,
        fontSize: "var(--text-sm)",
      }}
    >
      Aktiv
    </span>
  );
}

interface RowButtonProps {
  title: string;
  subtitle?: string;
  trailing?: ReactNode;
  onClick: () => void;
}

/** Tappable list row (≥56 px) with title, subtitle and trailing content. */
function RowButton({ title, subtitle, trailing, onClick }: RowButtonProps) {
  return (
    <button type="button" className="list-row" onClick={onClick}>
      <div className="list-row__body">
        <div className="list-row__title">{title}</div>
        {subtitle ? <div className="list-row__subtitle">{subtitle}</div> : null}
      </div>
      <div className="list-row__trailing">
        {trailing}
        <ChevronRight size={18} aria-hidden="true" />
      </div>
    </button>
  );
}

export default function TrainingPage() {
  const navigate = useNavigate();
  const { showToast } = useToast();

  const activeWorkout = useActiveWorkout();
  const plans = useLiveQuery(() => db.workoutPlans.toArray(), []);
  const exercisePreview = useLiveQuery(
    () => db.exercises.orderBy("name").limit(EXERCISE_PREVIEW_COUNT).toArray(),
    [],
  );
  const recentWorkouts = useLiveQuery(() => workoutLogRepository.listCompleted(5), []);

  const [starting, setStarting] = useState(false);

  const activePlan = plans?.find((p) => p.active);
  const todaySession = activePlan ? pickSessionForToday(activePlan) : undefined;

  async function handleStartPlannedWorkout() {
    if (starting || !activePlan || !todaySession) return;
    setStarting(true);
    try {
      // Never create a second active workout — resume the existing one instead.
      const existing = await workoutLogRepository.getActive();
      if (existing) {
        navigate(`/training/workout/${existing.id}`);
        return;
      }
      const [exercises, lastWeights] = await Promise.all([
        exerciseRepository.list(),
        loadLastWeights(),
      ]);
      const log = await startPlannedWorkout(activePlan, todaySession, exercises, lastWeights);
      navigate(`/training/workout/${log.id}`);
    } catch {
      showToast("Training konnte nicht gestartet werden. Bitte versuche es erneut.");
      setStarting(false);
    }
  }

  async function handleStartManualWorkout() {
    if (starting) return;
    setStarting(true);
    try {
      const existing = await workoutLogRepository.getActive();
      if (existing) {
        navigate(`/training/workout/${existing.id}`);
        return;
      }
      const log = await startManualWorkout();
      navigate(`/training/workout/${log.id}`);
    } catch {
      showToast("Training konnte nicht gestartet werden. Bitte versuche es erneut.");
      setStarting(false);
    }
  }

  return (
    <>
      <PageHeader title="Training" />

      {activeWorkout ? (
        <Card style={{ borderColor: "var(--accent)" }}>
          <div style={{ display: "flex", alignItems: "center", gap: "var(--space-3)", marginBottom: "var(--space-4)" }}>
            <Dumbbell size={26} color="var(--accent)" aria-hidden="true" />
            <div style={{ minWidth: 0 }}>
              <p style={{ fontWeight: 700 }}>Du hast ein laufendes Training</p>
              <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", overflowWrap: "anywhere" }}>
                {activeWorkout.name} · gestartet um {formatTime(activeWorkout.startedAt)}
              </p>
            </div>
          </div>
          <Button onClick={() => navigate(`/training/workout/${activeWorkout.id}`)}>
            Training fortsetzen
          </Button>
        </Card>
      ) : null}

      {plans === undefined ? (
        <LoadingState rows={2} />
      ) : activePlan ? (
        <Card>
          <span style={{ fontSize: "var(--text-sm)", fontWeight: 600, color: "var(--text-muted)" }}>
            Aktiver Plan
          </span>
          <p style={{ fontSize: "var(--text-lg)", fontWeight: 700, marginTop: "var(--space-1)", overflowWrap: "anywhere" }}>{activePlan.name}</p>
          <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", marginTop: "var(--space-1)" }}>
            {fitnessGoalLabels[activePlan.goal]} · {activePlan.daysPerWeek}× pro Woche
          </p>
          {todaySession ? (
            <p style={{ fontSize: "var(--text-md)", marginTop: "var(--space-3)" }}>
              Nächste Einheit: <strong>{todaySession.name}</strong>
              {todaySession.dayIndex != null
                ? ` (${weekdayNameDe(todaySession.dayIndex)})`
                : ""}
              {" · "}
              {todaySession.exercises.length}{" "}
              {todaySession.exercises.length === 1 ? "Übung" : "Übungen"}
            </p>
          ) : (
            <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", marginTop: "var(--space-3)" }}>
              Dieser Plan enthält noch keine Einheiten.
            </p>
          )}
          {todaySession && todaySession.exercises.length === 0 ? (
            <p style={{ fontSize: "var(--text-md)", color: "var(--text-muted)", marginTop: "var(--space-3)" }}>
              Diese Einheit hat noch keine Übungen — bearbeite den Plan, um loszulegen.
            </p>
          ) : null}
          <div style={{ marginTop: "var(--space-4)" }}>
            {activeWorkout ? (
              <Button onClick={() => navigate(`/training/workout/${activeWorkout.id}`)}>
                Training fortsetzen
              </Button>
            ) : (
              <>
                <Button
                  onClick={handleStartPlannedWorkout}
                  disabled={starting || !todaySession || todaySession.exercises.length === 0}
                >
                  <Play size={18} aria-hidden="true" /> Workout starten
                </Button>
                {todaySession && todaySession.exercises.length === 0 ? (
                  <Button
                    variant="secondary"
                    style={{ marginTop: "var(--space-2)" }}
                    onClick={() => navigate(`/training/plans/${activePlan.id}`)}
                  >
                    Plan bearbeiten
                  </Button>
                ) : null}
              </>
            )}
          </div>
        </Card>
      ) : (
        <Card>
          <EmptyState
            icon={ClipboardList}
            title="Kein aktiver Trainingsplan"
            text="Wähle einen Plan oder erstelle einen neuen, um direkt loszulegen."
            action={{ label: "Plan wählen", onClick: () => navigate("/training/plans") }}
          />
        </Card>
      )}

      <SectionHeader title="Diese Woche" />
      <WeekOverview />

      <SectionHeader
        title="Trainingspläne"
        action={{ label: "Alle", onClick: () => navigate("/training/plans") }}
      />
      {plans === undefined ? (
        <LoadingState rows={2} />
      ) : plans.length === 0 ? (
        <Card>
          <EmptyState
            icon={CalendarRange}
            title="Noch keine Trainingspläne"
            text="Erstelle einen Plan oder starte mit einer fertigen Vorlage."
            action={{ label: "Plan erstellen", onClick: () => navigate("/training/plans/new") }}
          />
        </Card>
      ) : (
        <Card style={{ paddingTop: "var(--space-1)", paddingBottom: "var(--space-1)" }}>
          {plans.map((plan) => (
            <RowButton
              key={plan.id}
              title={plan.name}
              subtitle={`${fitnessGoalLabels[plan.goal]} · ${plan.daysPerWeek}× pro Woche`}
              trailing={plan.active ? <ActiveBadge /> : undefined}
              onClick={() => navigate(`/training/plans/${plan.id}`)}
            />
          ))}
        </Card>
      )}

      <SectionHeader
        title="Übungen"
        action={{ label: "Alle Übungen", onClick: () => navigate("/training/exercises") }}
      />
      {exercisePreview === undefined ? (
        <LoadingState rows={3} />
      ) : exercisePreview.length === 0 ? (
        <Card>
          <EmptyState
            icon={Dumbbell}
            title="Noch keine Übungen"
            text="Die Übungsbibliothek ist leer. Lege eigene Übungen an."
            action={{
              label: "Zur Übungsbibliothek",
              onClick: () => navigate("/training/exercises"),
            }}
          />
        </Card>
      ) : (
        <Card style={{ paddingTop: "var(--space-1)", paddingBottom: "var(--space-1)" }}>
          {exercisePreview.map((exercise) => (
            <RowButton
              key={exercise.id}
              title={exercise.name}
              subtitle={`${muscleGroupLabels[exercise.muscleGroup]} · ${equipmentLabels[exercise.equipment]}`}
              onClick={() => navigate(`/training/exercises/${exercise.id}`)}
            />
          ))}
        </Card>
      )}

      <SectionHeader title="Letzte Workouts" />
      {recentWorkouts === undefined ? (
        <LoadingState rows={2} />
      ) : recentWorkouts.length === 0 ? (
        <Card>
          <EmptyState
            icon={History}
            title="Noch keine abgeschlossenen Workouts"
            text="Dein erstes Training erscheint hier, sobald du es abgeschlossen hast."
          />
        </Card>
      ) : (
        <Card style={{ paddingTop: "var(--space-1)", paddingBottom: "var(--space-1)" }}>
          {recentWorkouts.map((log) => (
            <RowButton
              key={log.id}
              title={log.name}
              subtitle={
                log.durationSeconds != null
                  ? `${formatDateShortGerman(log.date)} · ${formatDurationLong(log.durationSeconds)}`
                  : formatDateShortGerman(log.date)
              }
              onClick={() => navigate(`/training/workout/${log.id}/summary`)}
            />
          ))}
        </Card>
      )}

      <div style={{ marginTop: "var(--space-4)" }}>
        <Button variant="secondary" onClick={handleStartManualWorkout} disabled={starting}>
          Manuelles Workout starten
        </Button>
      </div>
    </>
  );
}
