import { describe, expect, it } from "vitest";
import { packageName } from "./index";

describe("@aid20/schema", () => {
  it("exposes its entry point", () => {
    expect(packageName).toBe("@aid20/schema");
  });
});
