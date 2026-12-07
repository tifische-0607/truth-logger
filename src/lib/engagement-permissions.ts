/**
 * Presentation helpers for engagement permissions. The database remains authoritative.
 * Detail editing is deliberately separate from operational and approval permissions.
 */
export function engagementActorRoles(
  projectRole: string | null,
  memberRole: string | null,
  globalRoles: readonly string[],
): string[] {
  // has_project_role recognises only global Owner/Curator. Management is
  // retained for detail editing, not as an operational project assignment.
  return [...new Set([
    ...[projectRole, memberRole].filter((role): role is string => role !== null),
    ...globalRoles.filter((role) => ["owner", "curator", "management"].includes(role)),
  ])];
}

export function hasEngagementRole(
  actorRoles: readonly (string | null)[],
  permittedRoles: readonly string[],
): boolean {
  return actorRoles.some((role) => role !== null && permittedRoles.includes(role));
}

export function canEditEngagementDetails(
  actorRoles: readonly (string | null)[],
  permittedRoles: readonly string[],
): boolean {
  return actorRoles.includes("management") || hasEngagementRole(actorRoles, permittedRoles);
}
