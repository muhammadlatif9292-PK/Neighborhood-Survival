export type NavSection = 'overview' | 'systems' | 'story' | 'assets' | 'roadmap';

export type SystemStatus = 'built' | 'in_progress' | 'missing';

export type SystemCategory =
  | 'Controls & Run'
  | 'Combat & Safety'
  | 'Story & World'
  | 'Kids & Houses'
  | 'Faith & Save'
  | 'Audio & Release';

export interface GameSystemItem {
  id: string;
  title: string;
  shortHint: string;
  category: SystemCategory;
  status: SystemStatus;
  progress: number;
  proofLabel: string;
  whatsWorking: string[];
  whatsMissing: string[];
  deviceTested: boolean;
}

export interface CoreMoment {
  id: string;
  title: string;
  shortState: string;
  readiness: number;
  detail: string;
}

export type StoryBeatStatus = 'decided' | 'planned';

export interface StoryBeat {
  id: string;
  period: string;
  shortTitle: string;
  mood: string;
  status: StoryBeatStatus;
  accentTone: 'dawn' | 'morning' | 'noon' | 'afternoon' | 'dusk' | 'night' | 'gold';
  locations: string[];
  summaryPoints: string[];
  ownerNote: string;
}

export interface OpeningBeat {
  step: number;
  title: string;
  playerLearns: string;
  stateLabel: string;
  stateTone: 'built' | 'partial' | 'new';
  detail: string;
}

export interface HeroProfile {
  name: string;
  fullName: string;
  age: string;
  build: string;
  appearance: string;
  lifeRole: string;
  familyBackground: string;
  nicknames: string[];
  worldLogic: string;
  strengths: string[];
}

export interface WorkflowRole {
  id: string;
  step: string;
  role: string;
  shortJob: string;
  guardrail: string;
}

export interface DecisionOption {
  id: string;
  label: string;
  shortPreview: string;
  details: string;
}

export interface OpenDecision {
  id: string;
  code: string;
  title: string;
  category: 'Story' | 'World' | 'Gameplay' | 'Faith' | 'Audio';
  prompt: string;
  options: DecisionOption[];
  selectedOptionId: string | null;
  customAnswer: string;
  parkedForLater?: boolean;
}

export type AssetRightsStatus = 'cleared' | 'needed' | 'recording' | 'private_only';

export type AssetCategory =
  | '3D Models'
  | 'World & Props'
  | 'Animations'
  | 'Voices & Audio'
  | 'Consent & Legal';

export interface AssetItem {
  id: string;
  title: string;
  category: AssetCategory;
  status: AssetRightsStatus;
  targetCount: string;
  detail: string;
  shareReady: boolean;
}

export interface KidCastTier {
  id: string;
  tierName: string;
  targetCount: string;
  roleSummary: string;
  traits: string[];
  consentsDone: number;
  consentsTotal: number;
}

export interface RoadmapPhase {
  phase: number;
  title: string;
  state: 'done' | 'active' | 'upcoming';
  exitGoal: string;
}

export interface RiskItem {
  id: string;
  title: string;
  severity: 'High' | 'Medium' | 'Low';
  shortAction: string;
  detail: string;
}

export interface PriorityAction {
  id: string;
  stepNumber: number;
  title: string;
  shortTag: string;
  targetView: NavSection;
  done: boolean;
}

export interface GameStudioState {
  systems: GameSystemItem[];
  storyBeats: StoryBeat[];
  decisions: OpenDecision[];
  assets: AssetItem[];
  priorities: PriorityAction[];
  kidTiers: KidCastTier[];
  lastUpdated: string;
}
