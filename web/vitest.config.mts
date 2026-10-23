import { defineConfig } from "vitest/config";

export default defineConfig({
  resolve: {
    // Resolves the "@/" alias from tsconfig.json.
    tsconfigPaths: true,
  },
  test: {
    environment: "jsdom",
    setupFiles: ["./vitest.setup.ts"],
    coverage: {
      include: ["src/**/*.{ts,tsx}"],
      // Generated shadcn primitives and Next.js route files aren't unit tested (async Server Components aren't supported by Vitest).
      exclude: ["src/components/ui/**", "src/app/**"],
    },
  },
});
