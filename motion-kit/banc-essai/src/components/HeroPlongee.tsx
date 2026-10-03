"use client";

import React, { useRef, useLayoutEffect } from "react";
import Image from "next/image";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

export interface HeroPlongeeProps {
  titleText?: string;
  baselineText?: string;
  tagText?: string;
  imageUrl?: string;
  bgColor?: string;
  titleColor?: string;
  overlayGradient?: string;
  onChapterUpdate?: (index: number) => void;
}

export const HeroPlongee: React.FC<HeroPlongeeProps> = ({
  titleText = "A K O U L A",
  baselineText = "L'instant suspendu entre deux horizons.",
  tagText = "Acte I · Le Passage du Seuil",
  imageUrl = "https://images.unsplash.com/photo-1544551763-46a013bb70d5?q=80&w=2070",
  bgColor = "#F8F4EE",
  titleColor = "#1C1714",
  overlayGradient = "linear-gradient(180deg, rgba(248,244,238,0.15) 0%, rgba(28,23,20,0.1) 40%, rgba(28,23,20,0.7) 100%)",
  onChapterUpdate,
}) => {
  const portalRef = useRef<HTMLElement>(null);
  const portalBgRef = useRef<HTMLDivElement>(null);
  const portalLettersRef = useRef<HTMLDivElement>(null);
  const portalEmblemRef = useRef<HTMLDivElement>(null);

  useLayoutEffect(() => {
    const ctx = gsap.context(() => {
      if (!portalRef.current || !portalLettersRef.current || !portalBgRef.current) return;

      const letters = portalLettersRef.current.querySelectorAll(".portal-char");
      const centerO = portalLettersRef.current.querySelector(".char-center-o");

      const portalTl = gsap.timeline({
        scrollTrigger: {
          trigger: portalRef.current,
          start: "top top",
          end: "+=1100",
          scrub: 0.9,
          pin: true,
          anticipatePin: 1,
          onUpdate: (self) => {
            if (self.progress < 0.25 && onChapterUpdate) onChapterUpdate(0);
          },
        },
      });

      if (portalEmblemRef.current) {
        portalTl.to(
          portalEmblemRef.current,
          { opacity: 0, y: -70, scale: 0.8, duration: 0.25, ease: "power2.inOut" },
          0
        );
      }

      // 3D Dispersion
      letters.forEach((el, index) => {
        if (el === centerO) return;
        const isLeft = index < letters.length / 2;
        portalTl.to(
          el,
          {
            xPercent: isLeft ? -160 : 160,
            yPercent: index % 2 === 0 ? -70 : 70,
            rotation: isLeft ? -20 : 20,
            scale: 6,
            opacity: 0,
            duration: 0.65,
            ease: "power2.in",
          },
          0.04
        );
      });

      // Hublot O
      if (centerO) {
        portalTl.to(
          centerO,
          { scale: 44, opacity: 0, duration: 0.92, ease: "power3.in" },
          0.06
        );
      }

      // Apparition du background
      portalTl.to(
        portalBgRef.current,
        { opacity: 1, duration: 0.7, ease: "power2.inOut" },
        0.1
      );
    }, portalRef);

    return () => ctx.revert();
  }, [onChapterUpdate]);

  // Decoupage du titre pour isoler la lettre centrale si besoin (ici on simule pour l'exemple)
  // Idéalement on passe un array de lettres ou on cherche un "O".
  const titleChars = titleText.replace(/\s+/g, "").split("");
  const midIndex = Math.floor(titleChars.length / 2);

  return (
    <section
      ref={portalRef}
      className="relative h-screen w-full overflow-hidden"
      style={{ backgroundColor: bgColor, perspective: "1300px" }}
    >
      {/* Fond Plongeant */}
      <div
        ref={portalBgRef}
        className="absolute inset-0 opacity-0 will-change-transform"
        style={{ transformStyle: "preserve-3d" }}
      >
        <div className="relative w-full h-full">
          <Image
            src={imageUrl}
            alt="Hero background"
            fill
            priority
            sizes="100vw"
            className="object-cover object-center"
          />
          <div className="absolute inset-0" style={{ background: overlayGradient }} />
        </div>

        <div className="absolute inset-0 flex flex-col items-center justify-end pb-24 px-6 text-center z-20 pointer-events-none text-white">
          <div className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-black/40 backdrop-blur-md border border-white/20 mb-3">
            <span className="text-[10px] tracking-[0.35em] uppercase font-mono">{tagText}</span>
          </div>
          <h2 className="text-3xl md:text-6xl font-normal tracking-wide max-w-3xl leading-snug mb-3 drop-shadow-lg">
            {baselineText}
          </h2>
          <p className="text-xs uppercase tracking-[0.3em] opacity-80 flex items-center gap-2">
            <span>Plongez</span><span>↓</span>
          </p>
        </div>
      </div>

      {/* Typographie Monolithique */}
      <div className="absolute inset-0 flex flex-col items-center justify-center z-10 px-4 pointer-events-none" style={{ color: titleColor }}>
        <div ref={portalEmblemRef} className="mb-6 md:mb-10 flex flex-col items-center text-center">
          <span className="text-[11px] md:text-[12px] tracking-[0.45em] uppercase font-semibold">
            Découvrez
          </span>
          <div className="mt-2 text-xs italic tracking-wider opacity-80">
            Scrollez pour traverser le portail
          </div>
        </div>

        <div
          ref={portalLettersRef}
          className="flex items-center justify-center gap-[2vw] will-change-transform select-none"
        >
          {titleChars.map((char, i) => {
            const isCenter = i === midIndex;
            return (
              <span
                key={i}
                className={`portal-char inline-block text-[15vw] md:text-[12vw] font-normal leading-none tracking-tight ${isCenter ? "char-center-o relative inline-flex items-center justify-center" : ""}`}
              >
                {char}
                {isCenter && (
                  <span className="absolute w-[32%] h-[46%] rounded-full border-2 border-current opacity-50 pointer-events-none" />
                )}
              </span>
            );
          })}
        </div>
      </div>
    </section>
  );
};
