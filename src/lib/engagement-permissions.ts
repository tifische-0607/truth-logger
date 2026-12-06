/**
 * Presentation helpers for engagement permissions. The database remains authoritative.
 * Detail editing is deliberately separate from operational and approval permissions.
 */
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
