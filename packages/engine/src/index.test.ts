import { describe, expect, it } from "vitest";
import { packageName } from "./index";

describe("@aid20/engine", () => {
  it("exposes its entry point", () => {
    expect(packageName).toBe("@aid20/engine");
  });

  it("runs without a DOM (node environment, R4.3)", () => {
    expect("window" in globalThis).toBe(false);
    expect("document" in globalThis).toBe(false);
  });
});
