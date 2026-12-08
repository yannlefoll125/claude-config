// Typecheck target only (never run): the drop-in import is the only caller-side change.
import { run, createSandbox, setCycle, markFailed } from "@ylefoll/kastellan/dropin";

export const go = async () => {
  setCycle(1, 3);
  const r = await run({ agent: undefined as never, sandbox: undefined as never, promptFile: "./x.md", kastellan: { role: "planner" } });
  markFailed(r.kastellan);
  const sb = await createSandbox({ branch: "b", sandbox: undefined as never });
  await sb.run({ agent: undefined as never, promptFile: "./x.md" });
};
