import { defineConfig } from "vitest/config";

// One Vitest run for the whole workspace: each package is a "project", named after its
// package.json. Default environment is `node` (no DOM), which the engine requires (R4.3).
// jsdom/browser mode arrives in M2 for the UI packages.
export default defineConfig({
  test: {
    projects: ["apps/*", "packages/*"],
  },
});
