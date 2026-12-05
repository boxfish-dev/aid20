import { describe, expect, it } from "vitest";
import { packageName } from "./index";

describe("@aid20/api", () => {
  it("exposes its entry point", () => {
    expect(packageName).toBe("@aid20/api");
  });
});
