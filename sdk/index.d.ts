export type OfficeStatus = "available" | "busy" | "away";
export type OfficeSprite = "red-sweater" | "blue-sweater" | "green-sweater" | "violet-sweater" | "elder";
export type Coworker = {
  id: string;
  name: string;
  /** Desks are numbered 0 to 8. Leave out to take a free one. */
  desk?: number;
  sprite?: OfficeSprite;
  status?: OfficeStatus;
  /** Shown in speech, e.g. "On it: Full-screen office". */
  task?: string;
  /** What it is doing now, e.g. "Editing styles.js". */
  step?: string;
};
export type OfficeOptions = {
  /** Where the host serves a copy of this package's assets/ folder. */
  assetBaseUrl?: string;
  user?: { name: string; sprite?: OfficeSprite; desk?: number; status?: OfficeStatus };
  /** Seated at their desks when the office opens. */
  coworkers?: Coworker[];
  onDeskChange?: (desk: number) => void;
  onStatusChange?: (status: OfficeStatus) => void;
  /** Called with each chat message the player sends. */
  onMessage?: (text: string) => void;
};
export type Office = {
  /** Resolves when the office is drawn; rejects if a file cannot be loaded. */
  ready: Promise<void>;
  /** Shows a chat line and a speech bubble. Actor ids: "you", "elder". */
  say: (actorId: string, text: string) => void;
  /** Ids: "you" or a coworker id. */
  setStatus: (id: string, status: OfficeStatus) => void;
  /** Replaces the coworkers. Whoever finds no free desk is not shown. */
  setCoworkers: (coworkers: Coworker[]) => void;
  destroy: () => void;
};
export function createOffice(container: HTMLElement, options?: OfficeOptions): Office;
