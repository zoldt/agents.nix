{ lib }:
let
  # Single source of truth for Trent's universal cross-repo rules, shared
  # between Home Manager (agents.rules) and standalone wrapped packages.
  defaultRules = {
    Context = [
      "Your context is a workspace, not a transcript: keep it holding only what the current work needs. Every turn re-sends the full conversation. Editing earlier content invalidates the cache from that point once; stale content costs tokens on every turn it stays. Once you've gotten what you need from a tool output, a dead end, or a finished subtask, replace it with the takeaway or remove it. Write anything you might need verbatim later to disk first."
      "Better still, keep material out of your context entirely: hand it to a sub-agent and take back only its answer. Give the sub-agent only the context its task needs, and run it on the cheapest model capable of the task. Large files, logs, broad searches, and exploratory digging rarely need to pass through your own context."
    ];
    Scope = [
      "Treat a docs-only request as docs-only. Put each rule with the component that owns it, and distinguish examples from requirements."
    ];
    Verification = [
      "Verify the requested outcome on the affected target before calling it fixed. For a live symptom, check the running client or service and distinguish an existing session from a fresh one. Report separately what was edited, checked, and activated."
      "When the owner reports a mismatch, recheck that observation before broadening the fix. Use the latest verified state and do not ask them to repeat a completed step."
    ];
    "Git handoff" = [
      "Finish code changes by running the repository checks, committing the intended diff, and pushing a permitted branch unless the owner asks to keep it local. Respect protected branches, PR policy, and deployment boundaries."
      "Work, commit, and push from the owner's live checkout. Use a separate worktree or clone only on request. Preserve unrelated edits; check the staged diff before committing and confirm the pushed branch and commit afterward."
      "A request to push is not a request to open another PR or merge. If a PR already covers the work, update its branch instead of opening a duplicate."
    ];
    "Issue tracking" = [
      "Track issues in the repository where the work belongs. If it has no repository, use `zoldt/.roadmap`."
    ];
    "Upstream-first API research" = [
      "Inspect actual public APIs, top-level exports, helpers, and live docs before writing custom code, wrappers, or glue — do not stop at the first snippet that appears to work. Prefer nixpkgs packages, upstream NixOS/Home Manager options, and built-in library helpers over custom code."
    ];
    "One way to do each thing" = [
      "Follow established repository conventions even when nearby code doesn't; update the rule alongside the implementation when a convention changes, and ask before introducing a new recurring convention."
    ];
    "Code is the docs" = [
      "Explain *why* in comments beside the code; keep README files as export/layout/command maps and AGENTS.md for rules."
    ];
    Shell = [
      "Use non-interactive flags (`cp -f`, `mv -f`, `rm -f`, `rm -rf`, `ssh -o BatchMode=yes`) so commands never hang waiting for confirmation."
    ];
  };

  renderRules =
    sections:
    let
      nonEmpty = lib.filterAttrs (_: rules: rules != [ ]) sections;
      renderSection = heading: rules: ''
        ## ${heading}

        ${lib.concatMapStrings (rule: "- ${rule}\n") rules}'';
      renderedSections = lib.mapAttrsToList renderSection nonEmpty;
    in
    if renderedSections == [ ] then
      ""
    else
      ''
        # Agent Instructions

        ${lib.concatStringsSep "\n" renderedSections}'';
in
{
  inherit defaultRules renderRules;
}
