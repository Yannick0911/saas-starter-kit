"use client";

import React from "react";

export interface TransitionGuillotineProps {
  leftColor?: string;
  rightColor?: string;
  badgeText?: string;
}

export const TransitionGuillotine: React.FC<TransitionGuillotineProps> = ({
  leftColor = "#C4623C",
  rightColor = "#D4A348",
  badgeText = "RUPTURE · TRANSITION",
}) => {
  return (
    <section
      className="relative w-full h-[24vh] md:h-[30vh] overflow-hidden bg-[#1C1714] flex items-center justify-center z-40 -mt-2"
      style={{
        clipPath: "polygon(0 0, 100% 4vw, 100% 100%, 0 calc(100% - 4vw))",
      }}
    >
      {/* Lame Gauche */}
      <div 
        className="blade-left absolute left-0 top-0 bottom-0 w-1/2 flex items-center justify-end pr-8"
        style={{ backgroundColor: leftColor }}
      >
        <div className="w-16 h-1 bg-[#FAF7F2]" />
      </div>

      {/* Lame Droite */}
      <div 
        className="blade-right absolute right-0 top-0 bottom-0 w-1/2 flex items-center justify-start pl-8"
        style={{ backgroundColor: rightColor }}
      >
        <div className="w-16 h-1 bg-[#1C1714]" />
      </div>

      {/* Estampille Centrale de Rupture */}
      <div className="blade-stamp relative z-10 px-8 py-4 bg-[#1C1714] text-[#FAF7F2] border-2 border-current shadow-2xl flex items-center gap-4 text-center">
        <span className="font-bold uppercase tracking-[0.35em] text-xs md:text-sm">
          {badgeText}
        </span>
      </div>
    </section>
  );
};
