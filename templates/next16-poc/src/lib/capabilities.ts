import { useSyncExternalStore } from "react";
import { prefersReducedMotion } from "@/lib/motion";

export type ExperienceEnvironment = {
  reducedMotion: boolean;
  finePointer: boolean;
  width: number;
};

/** Minimum viewport width required for rich desktop motion and 3D WebGL. */
export const MIN_EXPERIENCE_WIDTH = 900;

/** Rich motion gate (desktop fine pointer without reduced motion). */
export function canRunRichMotion(env: ExperienceEnvironment): boolean {
  return !env.reducedMotion && env.finePointer && env.width >= MIN_EXPERIENCE_WIDTH;
}

/** 3D WebGL gate (rich motion + hardware WebGL2). */
export function canRunExperience(env: ExperienceEnvironment, hasWebGL: () => boolean): boolean {
  return canRunRichMotion(env) && hasWebGL();
}

/** Detects software WebGL renderers that should fall back to 2D posters. */
export function isSoftwareRenderer(renderer: string): boolean {
  return /swiftshader|llvmpipe|softpipe/i.test(renderer);
}

function hasHardwareWebGL(): boolean {
  try {
    const gl = document
      .createElement("canvas")
      .getContext("webgl2", { failIfMajorPerformanceCaveat: true });
    if (!gl) return false;
    const info = gl.getExtension("WEBGL_debug_renderer_info");
    const renderer = String(gl.getParameter(info ? info.UNMASKED_RENDERER_WEBGL : gl.RENDERER));
    gl.getExtension("WEBGL_lose_context")?.loseContext();
    return !isSoftwareRenderer(renderer);
  } catch {
    return false;
  }
}

function readEnvironment(): ExperienceEnvironment {
  return {
    reducedMotion: prefersReducedMotion(),
    finePointer: window.matchMedia("(pointer: fine)").matches,
    width: window.innerWidth,
  };
}

let richMotionCache: boolean | undefined;
let experienceCache: boolean | undefined;
const noSubscribe = () => () => {};
const readRichMotion = () => (richMotionCache ??= canRunRichMotion(readEnvironment()));
const readExperience = () => (experienceCache ??= canRunExperience(readEnvironment(), hasHardwareWebGL));

export function useRichMotion(): boolean {
  return useSyncExternalStore(noSubscribe, readRichMotion, () => false);
}

export function useExperienceEnabled(): boolean {
  return useSyncExternalStore(noSubscribe, readExperience, () => false);
}
