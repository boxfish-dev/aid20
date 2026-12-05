import { describe, expect, it } from "vitest";
import { packageName } from "./index";

describe("@aid20/kb", () => {
  it("exposes its entry point", () => {
    expect(packageName).toBe("@aid20/kb");
  });
});
