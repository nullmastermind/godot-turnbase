# Godot Project — Code Intelligence

This is a Godot project. GitNexus is not supported here, so do not use GitNexus tools or GitNexus-specific workflows.

## Always Do

- Use codebase-retrieval, Grep, Glob, and Read to explore code and understand impact before editing.
- For Godot-specific work, prefer the Godot MCP tools when available, especially for scenes, nodes, scripts, project settings, and runtime testing.
- Read relevant scripts and scene files before changing behavior.
- When editing GDScript, validate changed scripts when possible.
- Before committing, review the changed files and verify the changes are limited to the requested scope.

## Never Do

- Do not use GitNexus commands, resources, skills, or impact-analysis requirements in this project.
- Do not edit `project.godot` directly; use Godot project-setting tools instead.
- Do not rename symbols with blind find-and-replace unless the scope has been checked with code search.

## Recommended Tools

| Task | Preferred tools |
|------|-----------------|
| Understand architecture / "How does X work?" | codebase-retrieval, Grep, Glob, Read, Godot MCP project/scene tools |
| Assess impact before edits | codebase-retrieval, Grep references, Read callers/callees |
| Trace bugs | codebase-retrieval, Grep, Read, Godot MCP runtime/editor tools |
| Rename / refactor | Grep references first, then targeted edits |
| Inspect scenes/resources | Godot MCP scene/resource tools, Read for raw `.tscn`/`.tres` files |
