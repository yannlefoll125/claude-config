/** Smoke export: proves the workspace package resolves from repo code. */
export const kastellanSmoke = "kastellan-ok";

export * from "./recorder.mts";
export * from "./audit.mts";
export * from "./audit-git.mts";
export * from "./instrument.mts";
export * from "./config.mts";
export * from "./pipelines.mts";
export { createDropin, type DropinOptions } from "./dropin.mts";
export { listReady, listOpen, type Ticket } from "./tracker.ts";
export * from "./doc-maintenance.mts";
export * from "./loop.mts";
export * from "./task-handler.mts";
export * from "./handlers/documentation.mts";
export * from "./run-elsewhere.mts";
