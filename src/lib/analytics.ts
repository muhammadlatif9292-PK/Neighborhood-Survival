import {
  AssetItem,
  AssetRightsStatus,
  GameStudioState,
  GameSystemItem,
  OpenDecision,
  SystemStatus,
} from '../types/game';

export interface StudioAnalytics {
  totalSystems: number;
  builtCount: number;
  inProgressCount: number;
  missingCount: number;
  overallCompletionPct: number;
  decidedBeatsCount: number;
  totalBeatsCount: number;
  decidedQuestionsCount: number;
  openQuestionsCount: number;
  totalQuestionsCount: number;
  clearedAssetsCount: number;
  neededAssetsCount: number;
  recordingAssetsCount: number;
  privateOnlyAssetsCount: number;
  totalAssetsCount: number;
  prioritiesDoneCount: number;
  totalPrioritiesCount: number;
  categoryBreakdown: Array<{
    category: string;
    built: number;
    inProgress: number;
    missing: number;
    avgProgress: number;
  }>;
}

export function isDecisionResolved(decision: OpenDecision): boolean {
  return Boolean(decision.selectedOptionId || decision.customAnswer.trim().length > 0);
}

export function getDecisionAnswerLabel(decision: OpenDecision): string {
  if (decision.customAnswer.trim().length > 0) {
    return decision.customAnswer.trim();
  }
  if (decision.selectedOptionId) {
    const found = decision.options.find((opt) => opt.id === decision.selectedOptionId);
    if (found) return found.label;
  }
  return 'Not decided yet';
}

export function computeStudioAnalytics(state: GameStudioState): StudioAnalytics {
  const totalSystems = state.systems.length;
  const builtCount = state.systems.filter((s) => s.status === 'built').length;
  const inProgressCount = state.systems.filter((s) => s.status === 'in_progress').length;
  const missingCount = state.systems.filter((s) => s.status === 'missing').length;

  const progressSum = state.systems.reduce((acc, s) => acc + s.progress, 0);
  const overallCompletionPct =
    totalSystems > 0 ? Math.round(progressSum / totalSystems) : 0;

  const totalBeatsCount = state.storyBeats.length;
  const decidedBeatsCount = state.storyBeats.filter((b) => b.status === 'decided').length;

  const totalQuestionsCount = state.decisions.length;
  const decidedQuestionsCount = state.decisions.filter(isDecisionResolved).length;
  const openQuestionsCount = totalQuestionsCount - decidedQuestionsCount;

  const totalAssetsCount = state.assets.length;
  const clearedAssetsCount = state.assets.filter((a) => a.status === 'cleared').length;
  const neededAssetsCount = state.assets.filter((a) => a.status === 'needed').length;
  const recordingAssetsCount = state.assets.filter((a) => a.status === 'recording').length;
  const privateOnlyAssetsCount = state.assets.filter((a) => a.status === 'private_only').length;

  const totalPrioritiesCount = state.priorities.length;
  const prioritiesDoneCount = state.priorities.filter((p) => p.done).length;

  const categoryMap = new Map<
    string,
    { built: number; inProgress: number; missing: number; sumProgress: number; count: number }
  >();

  for (const sys of state.systems) {
    const entry = categoryMap.get(sys.category) ?? {
      built: 0,
      inProgress: 0,
      missing: 0,
      sumProgress: 0,
      count: 0,
    };
    if (sys.status === 'built') entry.built += 1;
    else if (sys.status === 'in_progress') entry.inProgress += 1;
    else entry.missing += 1;
    entry.sumProgress += sys.progress;
    entry.count += 1;
    categoryMap.set(sys.category, entry);
  }

  const categoryBreakdown = Array.from(categoryMap.entries()).map(([category, val]) => ({
    category,
    built: val.built,
    inProgress: val.inProgress,
    missing: val.missing,
    avgProgress: val.count > 0 ? Math.round(val.sumProgress / val.count) : 0,
  }));

  return {
    totalSystems,
    builtCount,
    inProgressCount,
    missingCount,
    overallCompletionPct,
    decidedBeatsCount,
    totalBeatsCount,
    decidedQuestionsCount,
    openQuestionsCount,
    totalQuestionsCount,
    clearedAssetsCount,
    neededAssetsCount,
    recordingAssetsCount,
    privateOnlyAssetsCount,
    totalAssetsCount,
    prioritiesDoneCount,
    totalPrioritiesCount,
    categoryBreakdown,
  };
}

export function filterSystems(
  systems: GameSystemItem[],
  statusFilter: SystemStatus | 'all',
  categoryFilter: string,
  searchQuery: string
): GameSystemItem[] {
  const q = searchQuery.trim().toLowerCase();
  return systems.filter((item) => {
    if (statusFilter !== 'all' && item.status !== statusFilter) return false;
    if (categoryFilter !== 'All' && item.category !== categoryFilter) return false;
    if (q) {
      const hay = `${item.title} ${item.shortHint} ${item.category} ${item.proofLabel}`.toLowerCase();
      if (!hay.includes(q)) return false;
    }
    return true;
  });
}

export function filterAssets(
  assets: AssetItem[],
  statusFilter: AssetRightsStatus | 'all',
  categoryFilter: string
): AssetItem[] {
  return assets.filter((asset) => {
    if (statusFilter !== 'all' && asset.status !== statusFilter) return false;
    if (categoryFilter !== 'All' && asset.category !== categoryFilter) return false;
    return true;
  });
}

export function nextSystemStatus(status: SystemStatus): { status: SystemStatus; progress: number } {
  if (status === 'missing') return { status: 'in_progress', progress: 45 };
  if (status === 'in_progress') return { status: 'built', progress: 100 };
  return { status: 'missing', progress: 0 };
}

export function nextAssetStatus(status: AssetRightsStatus): AssetRightsStatus {
  if (status === 'needed') return 'recording';
  if (status === 'recording') return 'cleared';
  if (status === 'private_only') return 'cleared';
  return 'needed';
}

export function generateGameBibleMarkdown(state: GameStudioState): string {
  const stats = computeStudioAnalytics(state);
  const titleDecision = state.decisions.find((d) => d.id === 'dec-title');
  const gameTitle =
    titleDecision && isDecisionResolved(titleDecision)
      ? getDecisionAnswerLabel(titleDecision)
      : 'Neighborhood Survival (Working Title Open)';

  const lines: string[] = [
    `# ${gameTitle} — Studio Plan Snapshot`,
    `Updated: ${state.lastUpdated}`,
    '',
    '## Overall Readiness',
    `- Overall Progress: ${stats.overallCompletionPct}% (${stats.builtCount} built, ${stats.inProgressCount} in progress, ${stats.missingCount} missing)`,
    `- Story Acts: ${stats.decidedBeatsCount}/${stats.totalBeatsCount} decided`,
    `- Open Story Questions: ${stats.decidedQuestionsCount}/${stats.totalQuestionsCount} resolved`,
    `- Cleared Assets: ${stats.clearedAssetsCount}/${stats.totalAssetsCount} ready for sharing`,
    '',
    '## Hero & Dream-World Foundation',
    '- Hero: Hamad (Muhammad Hamad Latif) — 18, 170 cm, 75–80 kg, gym-trained, AI enthusiast, carpenter’s son',
    '- Forms of Address: Hamad, Mashra, Bayi, Bayya, Qari (used naturally by different speakers)',
    '- Setting: Intact real bedroom inside one American/European dream city (no muhalla map)',
    '- Opening Arc: Fajr bedroom → Empty street → Hand-to-hand fight → ESCAPE + Bandage → Infected kid reversal → Rust-seized revolver → Playful oil chase → ~3 rounds → Hollow steel pipe',
    '',
    '## Active Workflow',
    '- You (Approve & Tecno test) → ChatGPT (Story & review) → Claude (Batch specs & Godot 4.3 preflight) → AI Studio Neon (~5 files/batch) → GitHub cheap test CI + manual APK',
    '',
    '## Story & Creative Decisions',
  ];

  for (const dec of state.decisions) {
    const answer = getDecisionAnswerLabel(dec);
    const tag = isDecisionResolved(dec)
      ? 'DECIDED'
      : dec.parkedForLater
        ? 'PARKED'
        : 'OPEN';
    lines.push(`- [${tag}] ${dec.code} (${dec.title}): ${answer}`);
  }

  lines.push('', '## One-Day Story Arc (Fajr to Next Fajr)');
  for (const beat of state.storyBeats) {
    const noteSuffix = beat.ownerNote.trim() ? ` — Note: ${beat.ownerNote.trim()}` : '';
    lines.push(`- ${beat.period}: ${beat.shortTitle} [${beat.status.toUpperCase()}]${noteSuffix}`);
  }

  lines.push('', '## Assets & Recordings Checklist');
  for (const asset of state.assets) {
    lines.push(`- [${asset.status.toUpperCase()}] ${asset.title} (${asset.targetCount})`);
  }

  return lines.join('\n');
}
