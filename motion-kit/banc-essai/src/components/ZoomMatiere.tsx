"use client";

import React, { useRef, useLayoutEffect, useState } from "react";
import Image from "next/image";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { LucideIcon } from "lucide-react";
import { DynamicShaderBackground } from "./DynamicShader"; // On utilisera Lucide comme placeholder pour l'icône de palmier

gsap.registerPlugin(ScrollTrigger);

export interface ZoomMatiereProps {
  layer1: { image: string; title: string; subtitle: string };
  layer2: { image: string; title: string; subtitle: string };
  layer3: { image: string; title: string; tags: string[] };
  iris: { image: string; tag: string; title: React.ReactNode; useShader?: boolean };
  icon?: LucideIcon;
}

export const ZoomMatiere: React.FC<ZoomMatiereProps> = ({
  layer1,
  layer2,
  layer3,
  iris,
  icon: Icon,
}) => {
  const containerRef = useRef<HTMLElement>(null);
  const telemetryRef = useRef<HTMLDivElement>(null);
  
  const layer1Ref = useRef<HTMLDivElement>(null);
  const title1Ref = useRef<HTMLHeadingElement>(null);
  
  const layer2Ref = useRef<HTMLDivElement>(null);
  const title2Ref = useRef<HTMLHeadingElement>(null);
  
  const layer3Ref = useRef<HTMLDivElement>(null);
  const title3Ref = useRef<HTMLHeadingElement>(null);
  
  const irisContentRef = useRef<HTMLDivElement>(null);

  useLayoutEffect(() => {
    const ctx = gsap.context(() => {
      if (!containerRef.current || !layer1Ref.current || !layer2Ref.current || !layer3Ref.current || !irisContentRef.current) return;

      const zoomTl = gsap.timeline({
        scrollTrigger: {
          trigger: containerRef.current,
          start: "top top",
          end: "+=3000",
          scrub: 1.4,
          pin: true,
          anticipatePin: 1,
          onUpdate: (self) => {
            if (telemetryRef.current) {
              const p = self.progress;
              let altitude = "500 M";
              let focal = "24MM WIDE";
              let scaleDesc = "ÉCHELLE 1:10000";

              if (p > 0.28 && p <= 0.62) {
                const altNum = Math.round(500 - (p - 0.28) * (485 / 0.34));
                altitude = `${altNum} M`;
                focal = "50MM STANDARD";
                scaleDesc = "ÉCHELLE 1:500";
              } else if (p > 0.62) {
                const cmNum = Math.max(10, Math.round(1500 - (p - 0.62) * (1490 / 0.38)));
                altitude = cmNum >= 100 ? `${(cmNum / 100).toFixed(1)} M` : `${cmNum} CM`;
                focal = "105MM MACRO 1:1";
                scaleDesc = "ÉCHELLE 1:1";
              }
              const label = telemetryRef.current.querySelector(".telemetry-data");
              if (label) label.textContent = `${altitude}  ·  ${focal}  ·  ${scaleDesc}`;
            }
          },
        },
      });

      // Palier 1
      zoomTl
        .to(layer1Ref.current, { scale: 2.8, opacity: 0, duration: 1.6, ease: "power2.inOut" }, "+=0.4")
        .to(title1Ref.current, { letterSpacing: "0.6em", opacity: 0, duration: 1.1, ease: "power2.in" }, 0.4)
        // Palier 2
        .fromTo(layer2Ref.current, { scale: 0.82, opacity: 0 }, { scale: 1, opacity: 1, duration: 1.2, ease: "power2.out" }, "-=0.6")
        .fromTo(title2Ref.current, { opacity: 0, yPercent: 35 }, { opacity: 1, yPercent: 0, duration: 1.0, ease: "power2.out" }, "-=0.8")
        .to(layer2Ref.current, { scale: 2.5, opacity: 0, duration: 1.6, ease: "power2.inOut" }, "+=0.5")
        .to(title2Ref.current, { scale: 1.4, opacity: 0, duration: 1.0 }, "-=0.9")
        // Palier 3
        .fromTo(layer3Ref.current, { scale: 0.84, opacity: 0 }, { scale: 1, opacity: 1, duration: 1.2, ease: "power2.out" }, "-=0.5")
        .fromTo(title3Ref.current, { opacity: 0, scale: 0.9 }, { opacity: 1, scale: 1, duration: 1.0, ease: "power2.out" }, "-=0.6")
        // Iris
        .to(layer3Ref.current, { scale: 2.1, opacity: 0, duration: 1.4, ease: "power2.inOut" }, "+=0.4")
        .fromTo(irisContentRef.current, { clipPath: "circle(0% at 50% 50%)", opacity: 0 }, { clipPath: "circle(95% at 50% 50%)", opacity: 1, duration: 1.8, ease: "power2.inOut" }, "-=0.8");

    }, containerRef);
    return () => ctx.revert();
  }, []);

  return (
    <section ref={containerRef} className="relative h-screen w-full overflow-hidden bg-[#161311] text-[#FAF7F2]">
      {/* Télémétrie */}
      <div ref={telemetryRef} className="absolute top-10 inset-x-8 md:inset-x-14 z-30 flex items-center justify-between border-b border-stone-800/80 pb-4 text-xs font-mono uppercase tracking-[0.3em] text-[#ECC36F]">
        <div className="flex items-center gap-2">
          {Icon && <Icon className="w-4 h-4 text-[#ECC36F]" />}
          <span>Acte V · Plongée dans la Matière</span>
        </div>
        <span className="telemetry-data text-stone-300">500 M · 24MM WIDE · ÉCHELLE 1:10000</span>
      </div>

      {/* Layer 1 */}
      <div ref={layer1Ref} className="absolute inset-0 flex flex-col items-center justify-center will-change-transform">
        <div className="absolute inset-0">
          <Image src={layer1.image} alt={layer1.title} fill sizes="100vw" className="object-cover" />
          <div className="absolute inset-0 bg-gradient-to-t from-[#161311]/85 via-transparent to-[#161311]/40" />
        </div>
        <div className="relative z-10 text-center px-6 pointer-events-none">
          <h2 ref={title1Ref} className="text-5xl sm:text-7xl md:text-9xl font-normal tracking-wide mb-4 will-change-transform text-[#FAF7F2]">
            {layer1.title}
          </h2>
          <p className="text-sm md:text-base max-w-lg mx-auto text-stone-200 font-light">{layer1.subtitle}</p>
        </div>
      </div>

      {/* Layer 2 */}
      <div ref={layer2Ref} className="absolute inset-0 flex flex-col items-center justify-center will-change-transform opacity-0">
        <div className="absolute inset-0">
          <Image src={layer2.image} alt={layer2.title} fill sizes="100vw" className="object-cover" />
          <div className="absolute inset-0 bg-gradient-to-t from-[#161311]/85 via-transparent to-[#161311]/40" />
        </div>
        <div className="relative z-10 text-center px-6 pointer-events-none">
          <h2 ref={title2Ref} className="text-5xl sm:text-7xl md:text-9xl font-normal tracking-wide mb-4 will-change-transform text-[#FAF7F2]">
            {layer2.title}
          </h2>
          <p className="text-sm md:text-base max-w-lg mx-auto text-stone-200 font-light">{layer2.subtitle}</p>
        </div>
      </div>

      {/* Layer 3 */}
      <div ref={layer3Ref} className="absolute inset-0 flex flex-col items-center justify-center will-change-transform opacity-0">
        <div className="absolute inset-0">
          <Image src={layer3.image} alt={layer3.title} fill sizes="100vw" className="object-cover" />
          <div className="absolute inset-0 bg-gradient-to-t from-[#161311]/85 via-transparent to-[#161311]/40" />
        </div>
        <div className="relative z-10 text-center px-6 pointer-events-none">
          <h2 ref={title3Ref} className="text-5xl sm:text-7xl md:text-9xl font-normal tracking-wide mb-6 will-change-transform text-[#FAF7F2]">
            {layer3.title}
          </h2>
          <div className="flex flex-wrap justify-center items-center gap-4 md:gap-8 text-xs uppercase tracking-[0.25em] text-[#ECC36F] font-semibold">
            {layer3.tags.map((tag, i) => (
              <React.Fragment key={i}>
                <span className="flex items-center gap-1.5">{tag}</span>
                {i < layer3.tags.length - 1 && <span className="text-stone-600">·</span>}
              </React.Fragment>
            ))}
          </div>
        </div>
      </div>

      {/* Iris */}
      <div ref={irisContentRef} className="absolute inset-0 flex flex-col items-center justify-center will-change-transform opacity-0 z-20" style={{ clipPath: "circle(0% at 50% 50%)" }}>
        <div className="absolute inset-0">
          {iris.useShader ? (
            <DynamicShaderBackground color1="#1C1714" color2="#C4623C" color3="#D4A348" color4="#161311" speed={0.2} />
          ) : (
            <Image src={iris.image} alt="Epilogue" fill sizes="100vw" className="object-cover" />
          )}
          <div className="absolute inset-0 bg-gradient-to-t from-[#F8F4EE] via-transparent to-[#1C1714]/60" />
        </div>
        <div className="relative z-10 text-center px-8 max-w-4xl text-[#FAF7F2]">
          <span className="text-xs uppercase tracking-[0.35em] text-[#ECC36F] font-semibold block mb-3">
            {iris.tag}
          </span>
          <h2 className="text-4xl sm:text-6xl md:text-8xl font-normal text-center leading-[1.05] tracking-tight">
            {iris.title}
          </h2>
        </div>
      </div>
    </section>
  );
};
