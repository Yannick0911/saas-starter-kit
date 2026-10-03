"use client";

import React, { useRef, useLayoutEffect } from "react";
import Image from "next/image";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { LucideIcon } from "lucide-react";

gsap.registerPlugin(ScrollTrigger);

export interface Carte {
  image: string;
  imageLabel: string;
  imageAspect: string;
  className: string;
  parallaxY: number;
  parallaxRotate: number;
}

export interface DeriveCartesProps {
  headline: React.ReactNode;
  bgWords: string[];
  cards: Carte[];
  quoteText?: string;
  badgeText?: string;
  bgColorStart?: string;
  bgColorMid?: string;
  bgColorEnd?: string;
  textColor?: string;
  accentColor?: string;
  icon?: LucideIcon;
}

export const DeriveCartes: React.FC<DeriveCartesProps> = ({
  headline,
  bgWords,
  cards,
  quoteText,
  badgeText = "Acte II · La Terre Sauvage",
  bgColorStart = "#F8F4EE",
  bgColorMid = "#EFE8DC",
  bgColorEnd = "#F8F4EE",
  textColor = "#1C1714",
  accentColor = "#C4623C",
  icon: Icon,
}) => {
  const atmosphereRef = useRef<HTMLElement>(null);

  useLayoutEffect(() => {
    const ctx = gsap.context(() => {
      if (!atmosphereRef.current) return;

      const floatPlates = atmosphereRef.current.querySelectorAll("[data-parallax-y]");
      floatPlates.forEach((plate) => {
        const el = plate as HTMLElement;
        const speed = parseFloat(el.dataset.parallaxY || "0");
        const rotate = parseFloat(el.dataset.parallaxRotate || "0");
        gsap.to(el, {
          yPercent: speed * 32,
          rotation: rotate,
          ease: "none",
          scrollTrigger: {
            trigger: atmosphereRef.current,
            start: "top bottom",
            end: "bottom top",
            scrub: 1.2,
          },
        });
      });

      const bgAtmosphereWords = atmosphereRef.current.querySelectorAll(".bg-atmosphere-typo");
      bgAtmosphereWords.forEach((word, idx) => {
        gsap.to(word, {
          yPercent: idx % 2 === 0 ? -24 : 20,
          ease: "none",
          scrollTrigger: {
            trigger: atmosphereRef.current,
            start: "top bottom",
            end: "bottom top",
            scrub: 1.4,
          },
        });
      });
    }, atmosphereRef);
    return () => ctx.revert();
  }, []);

  return (
    <section
      ref={atmosphereRef}
      className="relative min-h-[135vh] pt-24 pb-36 px-6 md:px-16 overflow-hidden"
      style={{
        background: `linear-gradient(to bottom, ${bgColorStart}, ${bgColorMid}, ${bgColorEnd})`,
        color: textColor,
        perspective: "1200px"
      }}
    >
      {/* Typographie 2.5D */}
      <div className="absolute inset-0 pointer-events-none overflow-hidden select-none z-0">
        {bgWords.map((word, idx) => (
          <span
            key={idx}
            className={`bg-atmosphere-typo absolute font-normal tracking-wider leading-none select-none pointer-events-none will-change-transform ${
              idx === 0 ? "top-[6%] -left-6 text-[22vw]" : "top-[52%] -right-10 text-[22vw]"
            }`}
            style={{ WebkitTextStroke: `2px ${accentColor}59`, color: `${accentColor}0D` }}
          >
            {word}
          </span>
        ))}
      </div>

      {/* Titre */}
      <div className="max-w-4xl mb-20 lg:ml-16 relative z-20">
        <div className="inline-flex items-center gap-2 text-[11px] tracking-[0.35em] uppercase font-semibold mb-3" style={{ color: accentColor }}>
          {Icon && <Icon className="w-3.5 h-3.5" />}
          <span>{badgeText}</span>
        </div>
        <h2 className="text-4xl sm:text-6xl md:text-7xl font-normal leading-[1.08]">
          {headline}
        </h2>
      </div>

      {/* Composition Cartes */}
      <div className="relative w-full max-w-7xl mx-auto min-h-[105vh] z-10">
        {cards.map((card, i) => (
          <div
            key={i}
            data-parallax-y={card.parallaxY}
            data-parallax-rotate={card.parallaxRotate}
            className={`atmo-tilt-card absolute ${card.className} shadow-[0_25px_50px_-12px_rgba(0,0,0,0.15)] z-20 will-change-transform bg-white border border-black/5 transition-shadow duration-300`}
          >
            <Image src={card.image} alt={card.imageLabel} fill sizes="(max-width: 768px) 85vw, 42vw" className="object-cover" />
            <div className="absolute bottom-4 left-4 right-4 bg-white/95 backdrop-blur-md p-3.5 text-[11px] uppercase tracking-[0.2em] flex justify-between border border-black/5">
              <span className="font-semibold flex items-center gap-1.5" style={{ color: accentColor }}>
                {Icon && <Icon className="w-3 h-3" />}
                {card.imageLabel}
              </span>
            </div>
          </div>
        ))}

        {quoteText && (
          <div data-parallax-y="-0.8" className="absolute left-[5%] md:left-[8%] top-[38%] z-40 max-w-sm pointer-events-none will-change-transform">
            <div className="bg-white/95 backdrop-blur-md p-6 border-l-4 shadow-xl border border-black/5" style={{ borderColor: accentColor }}>
              <p className="font-serif italic text-xl md:text-2xl leading-snug">
                « {quoteText} »
              </p>
            </div>
          </div>
        )}
      </div>
    </section>
  );
};
