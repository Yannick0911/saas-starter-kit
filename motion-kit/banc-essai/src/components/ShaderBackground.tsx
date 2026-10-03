"use client";

import React, { useEffect, useState } from "react";
import { MeshGradient } from "@paper-design/shaders-react";

export interface ShaderBackgroundProps {
  color1?: string;
  color2?: string;
  color3?: string;
  color4?: string;
  speed?: number;
  className?: string;
}

export default function ShaderBackground({
  color1 = "#1C1714",
  color2 = "#C4623C",
  color3 = "#D4A348",
  color4 = "#161311",
  speed = 0.2,
  className = "",
}: ShaderBackgroundProps) {
  const [isReducedMotion, setIsReducedMotion] = useState(false);

  useEffect(() => {
    const mediaQuery = window.matchMedia("(prefers-reduced-motion: reduce)");
    setIsReducedMotion(mediaQuery.matches);
    
    const handler = (e: MediaQueryListEvent) => setIsReducedMotion(e.matches);
    mediaQuery.addEventListener("change", handler);
    return () => mediaQuery.removeEventListener("change", handler);
  }, []);

  // On mobile or reduced motion, we just render a fallback gradient
  if (isReducedMotion) {
    return (
      <div 
        className={`w-full h-full ${className}`}
        style={{
          background: `radial-gradient(circle at 0% 0%, ${color1}, transparent 50%), radial-gradient(circle at 100% 0%, ${color2}, transparent 50%), radial-gradient(circle at 100% 100%, ${color3}, transparent 50%), radial-gradient(circle at 0% 100%, ${color4}, transparent 50%)`,
          backgroundColor: "#1C1714"
        }}
      />
    );
  }

  return (
    <div className={`w-full h-full overflow-hidden ${className}`}>
      <MeshGradient
        colors={[color1, color2, color3, color4]}
        speed={speed}
      />
    </div>
  );
}
