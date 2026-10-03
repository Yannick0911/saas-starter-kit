"use client";

import React, { useRef, useLayoutEffect } from "react";
import Image from "next/image";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { LucideIcon } from "lucide-react";

gsap.registerPlugin(ScrollTrigger);

export interface DiptyqueItem {
  image: string;
  imageLabel: string;
  imageAspect: string;
  title: string;
  text: string;
}

export interface DiptyqueAsymetriqueProps {
  items: DiptyqueItem[];
  watermarkText?: string;
  badgeText?: string;
  bgColor?: string;
  textColor?: string;
  lineColor?: string;
  icon?: LucideIcon;
}

export const DiptyqueAsymetrique: React.FC<DiptyqueAsymetriqueProps> = ({
  items,
  watermarkText = "DIPTYQUE",
  badgeText = "Acte IV · Diptyque Opposé",
  bgColor = "#EFE8DC",
  textColor = "#1C1714",
  lineColor = "#D8CEBE",
  icon: Icon,
}) => {
  const splitRef = useRef<HTMLElement>(null);
  const splitLeftRef = useRef<HTMLDivElement>(null);
  const splitRightRef = useRef<HTMLDivElement>(null);

  useLayoutEffect(() => {
    const ctx = gsap.context(() => {
      if (!splitRef.current || !splitLeftRef.current || !splitRightRef.current) return;

      gsap.to(splitLeftRef.current, {
        yPercent: -18,
        ease: "none",
        scrollTrigger: {
          trigger: splitRef.current,
          start: "top bottom",
          end: "bottom top",
          scrub: 1.0,
        },
      });

      gsap.to(splitRightRef.current, {
        yPercent: 18,
        ease: "none",
        scrollTrigger: {
          trigger: splitRef.current,
          start: "top bottom",
          end: "bottom top",
          scrub: 1.0,
        },
      });
    }, splitRef);
    return () => ctx.revert();
  }, []);

  return (
    <section ref={splitRef} className="relative min-h-[110vh] overflow-hidden flex" style={{ backgroundColor: bgColor, color: textColor }}>
      {/* Filigrane central */}
      <div className="absolute inset-0 flex items-center justify-center pointer-events-none select-none z-0">
        <span
          className="text-[22vw] font-normal tracking-wider leading-none"
          style={{ WebkitTextStroke: "1.5px rgba(0, 0, 0, 0.1)", color: "transparent" }}
        >
          {watermarkText}
        </span>
      </div>

      {/* Badge Haut */}
      <div className="absolute top-8 left-1/2 -translate-x-1/2 z-20 flex items-center gap-2 text-[10px] tracking-[0.35em] uppercase font-semibold bg-white/70 px-4 py-1.5 rounded-full border border-black/10">
        {Icon && <Icon className="w-3.5 h-3.5" />}
        <span>{badgeText}</span>
      </div>

      {/* Ligne médiane asymétrique */}
      <div className="absolute left-[60%] top-0 bottom-0 w-px z-10" style={{ backgroundColor: lineColor }} />

      {/* Colonne Gauche (60%) : Images */}
      <div className="w-[60%] overflow-hidden z-10">
        <div ref={splitLeftRef} className="will-change-transform py-20 space-y-20 px-6 md:px-12">
          {items.map((item, i) => {
            const isEven = i % 2 === 0;
            const rotation = isEven ? "-rotate-1" : "rotate-2";
            return (
              <div key={i} className={`w-[90%] ml-auto shadow-xl transition-transform ${rotation}`}>
                <div className={`relative ${item.imageAspect} overflow-hidden bg-white border border-black/10`}>
                  <Image src={item.image} alt={item.imageLabel} fill sizes="50vw" className="object-cover" />
                </div>
                <div className="flex items-center gap-2 mt-2">
                  {Icon && <Icon className="w-3 h-3" />}
                  <span className="text-[10px] uppercase tracking-[0.2em] font-semibold opacity-70">
                    {item.imageLabel}
                  </span>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Colonne Droite (40%) : Textes */}
      <div className="w-[40%] overflow-hidden z-10">
        <div ref={splitRightRef} className="will-change-transform py-20 space-y-20 px-6 md:px-10">
          {items.map((item, i) => (
            <div key={i} className="flex flex-col justify-center min-h-[38vh]">
              <h4 className="text-2xl sm:text-3xl md:text-4xl font-normal leading-tight mb-4">
                {item.title}
              </h4>
              <p className="text-xs md:text-sm font-light leading-relaxed max-w-sm opacity-80">
                {item.text}
              </p>
              <div className="w-12 h-px mt-6" style={{ backgroundColor: textColor, opacity: 0.3 }} />
            </div>
          ))}
        </div>
      </div>
    </section>
  );
};
