import { describe, expect, it } from "vitest";

import { canEditEngagementDetails, engagementActorRoles, hasEngagementRole } from "./engagement-permissions";

describe("engagement operational roles", () => {
  const readers = ["owner", "lead_analyst", "analyst"];
  const voiders = ["owner", "engagement_lead", "lead_analyst", "analyst", "collection_operator", "data_steward"];

  it.each(["reviewer", "evidence_officer", "engagement_lead"])(
    "does not grant analyst decisions or second reads to a project %s with global analyst",
    (role) => {
      const roles = engagementActorRoles(role, role, ["analyst"]);
      expect(hasEngagementRole(roles, readers)).toBe(false);
    },
  );

  it.each(["reviewer", "evidence_officer"])(
    "does not grant candidate voiding to a project %s with global analyst",
    (role) => {
      expect(hasEngagementRole(engagementActorRoles(role, role, ["analyst"]), voiders)).toBe(false);
    },
  );

  it("keeps engagement-lead candidate voiding without granting analyst decisions", () => {
    expect(hasEngagementRole(engagementActorRoles("engagement_lead", "engagement_lead", ["analyst"]), voiders)).toBe(true);
  });

  it.each(["analyst", "lead_analyst"])("allows a project-assigned %s to read", (role) => {
    expect(hasEngagementRole(engagementActorRoles(role, role, ["analyst"]), readers)).toBe(true);
  });

  it("does not give unassigned staff analyst controls", () => {
    expect(hasEngagementRole(engagementActorRoles(null, null, ["analyst"]), readers)).toBe(false);
  });

  it("preserves both global Owner and Curator permissions", () => {
    const roles = engagementActorRoles("owner", null, ["owner", "curator", "analyst"]);
    expect(hasEngagementRole(roles, readers)).toBe(true);
    expect(hasEngagementRole(roles, ["curator"])).toBe(true);
  });

  it("keeps Management detail editing separate from analyst permissions", () => {
    const roles = engagementActorRoles("reviewer", "reviewer", ["management", "analyst"]);
    expect(canEditEngagementDetails(roles, ["owner", "engagement_lead"])).toBe(true);
    expect(hasEngagementRole(roles, readers)).toBe(false);
  });
});

describe("engagement detail permissions", () => {
  it("allows Management to edit a section otherwise limited to the engagement lead", () => {
    expect(canEditEngagementDetails(["management"], ["owner", "engagement_lead"])).toBe(true);
  });

  it("keeps existing project-role detail editors working", () => {
    expect(canEditEngagementDetails(["lead_analyst"], ["owner", "lead_analyst"])).toBe(true);
  });

  it("does not let the detail-editing rule grant a gate or approval role", () => {
    expect(hasEngagementRole(["management"], ["owner", "engagement_lead"])).toBe(false);
    expect(hasEngagementRole(["management"], ["curator"])).toBe(false);
  });

  it("refuses users without an eligible role", () => {
    expect(canEditEngagementDetails([null, "client_viewer"], ["owner", "engagement_lead"])).toBe(false);
  });
});
