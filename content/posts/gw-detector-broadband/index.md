+++
title = "Understanding and Improving Gravitational-Wave Detectors with AI"
date = 2026-12-27T00:00:00-06:00
author = "Hasith Vattikuti"
categories = ["Projects"]
tags = ["physics", "AI"]
draft = false
showtoc = true
math = true
thumbnail = "assets/zoo-layout.svg"
+++

>This post is about how I used Astra 6.3 to understand, design, and propose improvements in gravitational wave detectors. The work was heavily AI driven and anyone interested in the finer details can refer to [this repo](https://github.com/hasithv/gw-interferometry) put together by Astra.

Frontier models are great research partners--especially when given the ability to quickly verify and iterate on ideas. Coming from a background in physics, this makes perfect sense to me as a world with an abundance of experimental resources plus an intelligent experimenter creates the perfect environment for breakthroughs.

Even when I started working at TogetherAI to learn more about systems research, I've encountered just how crucial a fast verification loop was while optimizing SciML models with [Together Compiler](https://arxiv.org/abs/2611.14681v1), as well as in my day-to-day work, where I found that simulating model deployments can unlock new axes of scaling in designing new routing policies, schedulers, deployment configurations, etc. And I'm definitely not the only person who has realized this! After all, AI's success in code and math is almost entirely credited to the existence of compilers and Lean, which allow for fast verification of LLM output.

However, I've always felt that physics has been underrepresented on the stage of fields that AI excels at. One reason for this is that, at its heart, physics is an experimental field whose progress is ultimately measured by agreement between theory and nature. Nothing can, and definitely should not, sidestep this philosophy. Yet, much can still be learned by treating numerical simulations as our laboratory, and I conjecture that what's quick-to-verify and entirely virtual can be tokenmaxxed by LLMs.

## Gravitational Wave Detectors

One idea for an AI + Physics proving ground came to me at a [NeurIPS workshop talk](https://neurips.cc/virtual/2026/loc/sydney/workshop/137492), where [Mario Krenn](https://mariokrenn.wordpress.com/) with the [LIGO](https://www.ligo.caltech.edu/) team presented a [zoo](https://github.com/artificial-scientist-lab/GWDetectorZoo) of interesting ML-generated gravitational wave (GW) detector designs that often outperformed human-generated baselines in simulation.

For some background before we look at ML designs, human-designed GW detectors are typically laid out in a fairly simple manner as shown in the following figure (ignoring the incredible experimental efforts to actually realize all the fine details):

{{< figure src=`assets/michelson-readout.svg` alt=`A Michelson interferometer with a dark output and with a passing gravitational wave` width="620" caption=`Figure 1. In a simple Michelson interferometer the returning X and Y fields (blue and teal) cancel at the readout. A passing wave changes their relative phase, leaving a nonzero sum (orange). The dashed marks show the original mirror positions. The length and phase changes are exaggerated.` >}}

Usually, a detector is configured such that lasers that travel down separate arms combine to destructively interfere and produce a dark spot on a readout sensor. However, when a GW passes through, it stretches space along one arm and contracts it along another. This differential in length causes the two light beams to travel different lengths and thus be more in phase so that the combined light no longer perfectly cancels out and can be detected.

The challenge in doing this comes from the fact that, unlike our exaggerated example, GWs are incredibly weak, fast moving waves that only stretch/squish space by a factor of around $10^{-21}$. For reference, this would shift LIGO's 4km arms by $2\times 10^{-18}\text{ m}$, which is about 1000x smaller than the radius of a proton. This means that GW detectors have to be incredibly precise, operating with extreme precision where the quantization of light introduces inherent quantum noise in addition to noise from imperfect/moving mirrors and even seismic activity. However, if the detector is carefully arranged, the direct quantum noise and the noise from mirror motion can cancel each other out--which is what experimentalists (or ML algorithms) strive to achieve to isolate a pure signal.

The way this isolation is quantified is through strain amplitude spectral density (strain ASD), $\sqrt{S_{h}(f)}$, which is a ratio of the spectral density of the amplitude of the noise and the detector's sensitivity, $H$, to a GW's stretch/contraction factor (also known as strain):
$$ \sqrt{S_h(f)} = \frac{\sqrt{S_{y,\mathrm{noise}}(f)}}{|H(f)|}$$
expressed as a function of the GWs frequency $f$ (we will often leave out this dependence for brevity). So, one can read a strain ASD curve loosely as the ratio of noise to signal. Ligo's strain ASD looks like

{{< figure src=`assets/ligo-hanford-asd.svg` alt=`Measured strain amplitude spectral density at LIGO Hanford from 10 to 2,000 Hz` width="570" caption=`Figure 2. LIGO Hanford on 4 January 2020. The lower the curve, the smaller the strain the detector can resolve at that frequency for a given bandwidth. [Calibrated O3b spectrum, Evan Goetz (LIGO-G2100674)](https://dcc.ligo.org/LIGO-G2100674/public).` >}}

Out of the many ML-generated detectors in the zoo, the presenter pointed out one particular design that his team found perplexing.

{{< figure src=`assets/zoo-layout.svg` alt=`Zoo Broadband with M6 between the two arms and the filter network` width="520" caption=`Figure 3. Our two-pump reconstruction of Zoo Broadband. M6 sits between the two 4 km arms and the 3 km filter network. S marks the squeezed input (which we can ignore for now). Adapted from [Krenn, Drori & Adhikari, Fig. 4(a)](https://doi.org/10.1103/PhysRevX.15.021012)` >}}

This detector, meant to be sensitive to GWs on a wide spectrum of frequencies, deviates a lot from the standard interferometer presented above, outperforms human designs, and apparently heavily relies on a mirror, M6, that reflects only ~6.5% of light back to the arms. Even tuning the reflectivity of M6 up just to 7% doubles quantum noise at 30Hz.

| M6 reflectivity | quantum strain ASD at 30 Hz ($10^{-25}/\sqrt{ \text{Hz} }$) |
| --------------: | ----------------------------------------------------------: |
| 6.6% (original) |                                                       2.602 |
|              7% |                                                       5.055 |
|           31.7% |                                                     176.919 |
|             88% |                                                     900.526 |

Since these designs were generated and tested in simulation, unraveling the mystery of the zoo broadband detector presented itself as a perfect target for Astra 6.3

## Theoretical Analysis of the Network

>This is an overview, but more details can be found in this AI-generated [report](https://github.com/hasithv/gw-interferometry/blob/main/reports/broadband.pdf)

After a week prompting and grinding [interferometry physics](https://pmc.ncbi.nlm.nih.gov/articles/PMC5256003/pdf/41114_2016_Article_5.pdf), Astra was able to present this very satisfying tale of geometric sums and linear systems to explain the mechanisms of the optical network:

**Explanation**
The full readout of a GW detector can be broken up into two terms: the signal and the noise term
$$
y = y_{\text{signal}} + y_{\text{noise}}
$$
where the signal can be represented as a linear transformation of the GWs strain,
$$
y_{\text{signal}} = H(f)h(f),
$$
and the noise is made up of a direct noise term, $d$ (from just pure quantum noise traversing the detector), and also an optomechanical term which is the result of quantum fluctuations moving the mirrors through [radiation pressure](https://en.wikipedia.org/wiki/Cavity_optomechanics#Radiation_pressure_force),
$$ y_{\text{noise}}(f) = \underbrace{d(f)}_{\text{Direct contribution}} + \underbrace{C(f)x(f)}_{\text{Contribution from mirror motion}}. $$
It is worthwhile to study $Cx$ some more; the $C$ term is essentially a way to convert mirror motion throughout the network, $x$, into a light fluctuation, but $x$ itself is caused by net forces on the mirror and also causes further feedback forces due to the [optical spring effect](https://en.wikipedia.org/wiki/Cavity_optomechanics#Optical_spring_effect). These relationships are written as
$$
Z(f)x(f) = F_{\text{total}}(f)
$$
and
$$
F_{\text{feedback}} = -K(f)x(f),
$$
respectively. Where $Z(f)$ describes the force required to move the mirrors some unit distance and $-K(f)$ functions as the spring constant here. We can combine them both by saying that the non-feedback forces are just $F$ and substituting:
$$
Zx = F - Kx \implies x = \frac{F}{Z + K}.
$$
Thus, the expanded noise fluctuation which we want to cancel out to zero is
$$y_{\text{noise}} = d + \frac{C F}{Z +K} \approx 0$$
The two terms still largely cancel at 7% reflectivity, but the small mismatch in Figure 4 caused a ~15x increase the total quantum strain ASD at 30 Hz, from 0.772 to 4.397 in units of $10^{-25}/\sqrt{\mathrm{Hz}}$.

{{< figure src=`assets/zoo-cancellation-arrows.svg` alt=`At 30 Hz the direct and motion arrows nearly oppose each other. The orange arrow shows their sum at 6.57% and 7% M6 reflectivity.` width="640" caption=`Figure 4. Each arrow’s length gives the amplitude and its direction gives the phase, with the direct contribution $d$ (blue) pointing right in both panels. Follow blue, then mirror motion $Cx$ (teal). Perfect cancellation would bring you back to the black dot. The orange arrow shows how far you miss it. At 7%, the arrows differ more in length and angle, so the noise left from this one fluctuation grows from 0.772 to 4.397 in units of $10^{-25}/\sqrt{\mathrm{Hz}}$. Both lower panels use the same 30× zoom.` >}}

The authors suggests that the cancellation comes from some interplay with how M6 contributes to a weak optical spring effect that arises from the low amount of reflected light sent back to the arms. So we ask, "what exact configurations in the detector are behind this interplay"?

To answer this, we need to isolate the effects of M6, which we can reasonably suspect to be a key player here, by expressing the critical parts of the network in terms of M6's parameters. We begin by abstracting away the arms side of the network as just one mirror whose only degree of freedom is the difference between arm lengths: $x = L_{X} - L_{Y}.$

{{< figure src=`assets/zoo-arms-reduced.svg` alt=`The X arm lengthens and the Y arm shortens. Their combined response is represented by a single reflector A.` width="600" caption=`Figure 5. The X arm lengthens as the Y arm shortens. From M6, the two arms look like one mirror with reflection coefficient $A(f)$ and displacement $x=\delta L_X-\delta L_Y$. M6 and the filter remain separate.` >}}

To do this, we need to treat each path that incoming light could possibly take to exit the arm network as a sum in an infinite series, and the final sum will be the 'effective reflected light'. The new 'effective mirror' that replaces the arms is governed by the reflection amplitude multiplier
$$
A=\frac{\gamma - q}{\gamma + q}
$$
where $q$ is related to the frequency (along with an optical loss term), and $\gamma$ is the effective escape width of the arms (a parameter that determines how fast an electric field 'leaks' out of a two mirror cavity).
$$\gamma = \frac{\gamma_{X} + R \gamma_{Y}}{T}, \quad q=if +\delta$$
And $R$ and $T$ are the reflection and transmission coefficients of the beam splitter BS1. So, an incoming field $E(f)$ from the M6 mirror going to the arms would be reflected back as $A E(f)$. To understand the dependence on $f$ and $\gamma$ better, ignoring optical losses $\delta$, we note that

| Frequency    | Reflection $A$ |
| ------------ | -------------- |
| $f\ll\gamma$ | $\approx 1$    |
| $f=\gamma$   | $-i$           |
| $f\gg\gamma$ | $\approx-1$    |

Furthering this line of reasoning, we can also combine the arms and M6 into one module, which gives us an optical response of
$$A_o= r^* + \frac{t^2A}{1-rA},$$
where $r$ and $t=i\sqrt{1-|r|^2}$ are the reflectivity and transmissivity of M6, respectively.

{{< disclosure "Deriving the arms + M6 reflection coefficient" >}}
To show the explicit derivation since this is easy enough, given the M6 reflection coefficient $r$, an incoming field from M6 headed towards the arms with amplitude $E_{0}$, we get a geometric series like
$$ E_{\mathrm{total}} =E_{0}\left[1+rA+(rA)^2+\cdots\right] = \frac{E_{0}}{1-rA} $$
where each term represents a different number of bounces off between M6 and the arms:

{{< figure src=`assets/zoo-visits.svg` alt=`Successive visits to the arms, with light transmitted and reflected at every encounter with M6` width="460" caption=`Figure 6. From top to bottom, M6 reflects part of the incident field immediately (gray). Each return from the arms (teal) splits again, sending a fraction back toward the arms (blue) and the rest toward the filter, neglecting loss.` >}}

| Visit | Field arriving at arms |
| ----- | ---------------------- |
| 1     | $E_0$                  |
| 2     | $rAE_0$                |
| 3     | $(rA)^2E_0$            |
| 4     | $(rA)^3E_0$            |

Taking into account the one immediate reflection off of M6 and the transmission coefficient of M6, $t=i\sqrt{1-|r|^2}$, to make the arms and M6 one module, we find that the reflection coefficient for an incident field on M6 headed going from the filter towards the arms is
$$A_o= \underbrace{r^*}_{\text{Prompt reflection}} + \underbrace{\frac{t^2A}{1-rA}}_{\text{Repeated reflections}}.$$
{{< /disclosure >}}

Without optical losses, we observe that $|A_{o}|^2=1$ independently of $r$, but this doesn't mean that the reflectivity of M6 has no effect on the optical response of the arms and M6. A more illuminating way to rewrite $A_{o}$ is
$$
A_{o} = e^{-2i\nu} \left(1 - \frac{2\mathrm{Re}(W)}{(\delta + \mathrm{Re}(W)) + i(f + \mathrm{Im}(W))}\right)
$$
Where $W = \gamma (1-r)/(1+r)$ and  $\nu = \arg(1+r)$. We assumed $\gamma \in \mathbb{R}$ to due to a resonant tuning assumption (details in the repo), but $W$ is generally complex as M6 introduces an additional reflection phase. This form allows us to see that $A_{o}$ is broken down into a frequency-independent (prompt reflection) response as well as a frequency dependent resonant response that is associated with light stored in the effective optical cavity of the arms+M6.

Further, we note that the real part of $W$ contributes to the escape bandwidth and internal decay, whereas the imaginary part determines the resonant frequency of the response (at frequency $f_{res} = -\mathrm{Im}(W)$, we get the strongest reinforcements from the resonance term). And since $W$ itself is controlled directly by M6 with
$$
W = \gamma \frac{1-r}{1+r},
$$
it is a good candidate to study in order to explain the network's sensitivity to M6.

{{< figure src=`assets/zoo-resonance.svg` alt=`Normalized resonance curves and field decay for the arms alone and with M6` width="610" caption=`Figure 7. M6 broadens the [optical resonance](https://www.rp-photonics.com/optical_resonators.html) (left). When the drive stops, the stored field falls to $1/e$ of its initial amplitude in 337 µs with M6, compared with 566 µs for the arms alone (right). Both plots neglect internal loss.` >}}

Now, the missing piece to fully connect the field incoming to the M6 and arms module, $v$, to the outgoing field, $u$, is to account for the radiation pressure and various optical/mechanical couplings between mirror motion and incoming fields. The output, $u$, is written as
$$ u=\underbrace{A_ov}_{\text{Reflection}} +\underbrace{a_ox}_{\text{Mirror motion}}, $$
and mirror motion is once again expressed as a combination of the previously discussed incoming-light-induced radiation pressure and the optical spring effect:
$$ F_o= Zx =\underbrace{L_ov}_{\text{Radiation pressure}} -\underbrace{K_ox}_{\text{Optical spring}}. $$
It is convenient to write these in an 'optical resonance matrix' like:
$$ \begin{bmatrix} u\\ F_{o} \end{bmatrix} = \begin{bmatrix} A_o & a_o\\ L_o & -K_o \end{bmatrix} \begin{bmatrix} v\\ x \end{bmatrix} $$
where we can derive the following expressions:
$$ D(f)=\frac{\sqrt{J\operatorname{Re}(W)/(kc)}}{q+W} $$
$$ \begin{aligned} L_o&=-ie^{-i(\alpha+\nu)}D\\[4pt] a_o&=-kc\,e^{i(\alpha-\nu)}D \end{aligned} $$
$$ K_o= \frac{J\operatorname{Im}(W)} {(q+\operatorname{Re}(W))^2+ \operatorname{Im}(W)^2}, $$
in which $J \propto P/\gamma$ is an optomechanical coupling strength parameter ($P$ is the total injected laser power) and $\alpha$ the phase of the stored carrier field (the 'main' resonant frequency field that is circulating through the cavity). This is a really convenient set of equations since they are all clearly tunable with just $W, J$, and  $\delta$, and--as we are about to find--are easily extendable to account for the rest of the network on the filter side.

Recalling that force is simply $Zx$ ($Z$ is a collection of fundamental, mechanical constants each of the detector's mirrors), we see
$$
F_{o} = Zx \implies x = \frac{L_{0}v}{Z + K}
$$
which allows us to write the output as
$$ u = A_ov+\frac{a_oL_ov}{Z+K_o} $$
Notice how the form of the Arms+M6 module's output field, $u$, is very similar to that of the final readout noise (where we assumed WLOG that $h=0$), $y_{\text{noise}}$:
$$y_{\text{noise}} = d + \frac{C F}{Z +K}.$$
This is fully intentional as it now allows us to find simple relationships that take us from an incoming $v$ to the overall network noise terms:

| Contribution              | Arms + M6 module | Full detector |
| :------------------------ | :--------------: | :-----------: |
| Direct response           |     $A_o v$      |      $d$      |
| Motion-induced numerator  |    $a_o L_o v$   |     $CF$      |
| Optical rigidity          |      $K_o$       |      $K$      |

But the cool thing is that we don't need to do all the work to find all these transformations. Instead, we can simply rewrite $v$ as a function of an incoming portion as well as feedback from the outgoing field from the arms+M6:
$$
v = v_{\text{in}} + Bu
$$
where the complex optical response of the return path is captured by $B$ and are calculated in more detail in the full report. For this equation (which we established is all we need to care about) to be preserved across modifications of $B$ and $u$, we just need to make sure the relative phase between $v_{\text{in}}$ and $Bu$ are preserved.

Now, here is where we see the payoff with $W$ and the resonant matrix. Suppose we modify M6's reflectivity from $r \to r'$ and want to compensate for it. First, we begin by restoring the original arms+M6 optical response through finding the right configuration to restore the original $W, J, \delta$ coefficients. For $W,$ this means finding a $\gamma'$ such that
$$
W' = W \implies \gamma' \frac{1-r'}{1+r'} = \gamma \frac{1+r'}{1-r'}
$$
$$
\implies \gamma' = W \frac{1+r'}{1-r'}.
$$
To restore $J'$ to $J$, simply recall that $J \propto P/\gamma$, where $P$ is the total injected laser power. Thus, we modify the power such that
$$
J' = J \implies P' = P\frac{\gamma'}{\gamma}.
$$
Finally, restoring $\delta'$ to $\delta$ is a matter of physically modifying the mirrors/arms for light fields to incur more losses as it propagates through the network. Now that we know exactly what $W', \gamma',$ and $\delta$ we need, it is fairly easy to tune parameters of the arms + M6 to get them.

After tuning, we get the modified optical response matrix elements
$$ \begin{aligned} A_o'&=A_o e^{-2i\Delta\nu}\\ a_o'&=a_o e^{i(\Delta\alpha-\Delta\nu)}\\ L_o'&=L_o e^{-i(\Delta\alpha+\Delta\nu)}\\ K_o'&=K_o. \end{aligned} $$
This is really, really nice since all we need to get the same exact output $u$ from the arms+M6, which has a direct correspondence to $y_{\text{noise}}$, is simply account for the final remaining phase change $\Delta \nu$ and $\Delta \alpha$ terms! This is far simpler than all the relationships behind a full optical network and its feedbacks.

In fact, the only change we need to make to preserve the phase relative to the incoming field is
$$
\arg\left(\frac{B'u'}{v'_{\mathrm{in}}}\right) = \arg\left(\frac{Bu}{v_{\mathrm{in}}}\right)$$
and this can be fairly easily solved as long as we do the tedious legwork in determining $B$.

Thus, modifications to the arms+M6 network can be repaired by preserving $W, \delta$ and $J$ (the variables that the optical resonance matrix depends on), and also finding the right filter adjustments to set the right relative phases.

## Tuning M6

Now, we verify our hypothesis that optical resonance terms, $W, J$, and $\delta$, can be used to explain network response to modifications.

First, recall the authors of the original paper suggest that the light reflected light produces a weak optical spring effect. If this were the sole explanation, then we should be able to increase the original detector's M6 reflectivity from 6.6% reflectivity to 15%, and restoring the resonance of the spring through manipulation of mirror phases and transmissions should repair the quantum noise. But we find that this is a pretty weak argument since multiple different ways of restore resonance don't admit a fix:

| M6 reflectivity | Compensating adjustments     | Resonance (Hz) | Quantum noise at 30 Hz | Noise relative to original |
| --------------: | ---------------------------- | -------------: | ---------------------: | -------------------------: |
|       **6.57%** | **Original detector**        |     **23.942** |              **2.602** |                  **1.00×** |
|             15% | None                         |         20.481 |                 69.509 |                     26.71× |
|             15% | M6 phase + BS1 transmission  |         23.942 |                  3.273 |                      1.26× |
|             15% | BS1 transmission + BS2 phase |         23.942 |                 26.067 |                     10.02× |
|             15% | M6 phase + M2 transmission   |         23.942 |                 92.539 |                     35.56× |
|             15% | M6 phase + BS2 phase         |         23.942 |                115.076 |                     44.22× |
|             15% | M6 phase + M8 phase          |         23.942 |                139.492 |                     53.60× |

Using our analytic method of tracing the effects of $W$ through the network, however, gives us much more consistent results. Between the original 6.6% reflectivity of M6 to a modified 15% reflectivity, we see how each successive repair with our analytically derived correction brings us closer to the original network's performance:

| Properties restored                  | Noise at 30 Hz | Maximum ASD deviation across band |
| ------------------------------------ | -------------: | --------------------------------: |
| Original detector                    |          2.602 |                                 — |
| Nothing                              |         69.509 |                            2,571% |
| Optical spring pole                  |          3.273 |                            25.77% |
| $W$ alone                            |          3.655 |                            40.44% |
| $W,J$                                |          3.863 |                            48.45% |
| $W,J$ + phase corrections            |          2.628 |                             1.00% |
| **Full repair including arm mixing** |      **2.603** |                        **0.029%** |

Visually, the ASD curves of the original and the repaired detector are near-perfect matches. We can also go much farther above and below the original reflectivity, from 0.0685% to 99.9%, while staying within reasonable strain error at 30 Hz.

{{< figure-pair left=`assets/zoo-m6-repair.svg` leftAlt=`Simulated quantum strain spectra before and after changing M6 to 15%, with the repaired spectrum’s fractional deviation below` right=`assets/zoo-m6-sweep.svg` rightAlt=`Quantum strain ASD at 30 Hz for changes to M6 alone and with analytical compensation` caption=`Figure 8 (left). Original and repaired spectra after changing M6 to 15% reflectivity; the lower panel shows their fractional deviation. Figure 9 (right). Quantum strain ASD at 30Hz across multiple M6 reflectivities, with and without repair.` >}}

## Simplifying and Improving the Detector

The analytic understanding of the network was so elegant, in fact, that Astra was able to further relax the constraint that $\gamma$ is real to reformulate $W$ such that we can entirely remove M6 by adjusting BS1/M2 transmissions (full derivation in repo)! And, again, the repaired network behaves almost exactly like the original one

{{< figure src=`assets/zoo-no-m6-asd.svg` alt=`Simulated quantum ASD before and after removing M6 and retuning the eight-mirror layout` width="526" caption=`Figure 10. Removing M6 alone (orange) raises the quantum noise at 30 Hz by a factor of 11. After retuning (dashed teal), the eight-mirror detector matches Zoo Broadband to within 0.1% across 30–5,000 Hz.` >}}

I wanted to see how simple and performant of a design Astra could develop from these findings, and it came up with a new detector design with 2 less mirrors that actually out performed the original zoo broadband detector. No ML algorithm required!

{{< figure src=`assets/zoo-seven-layout.svg` alt=`P7b seven-mirror layout with one split pump, two 4 km arms and a 3 km filter` width="526" caption=`Figure 11. In P7b, a single laser feeds both 4 km arms. The signal leaves BS1 without passing through M6, and two mirrors (M7 and M8) form the 3 km filter. The local oscillator (LO) provides the reference beam for the readout.` >}}

Across both quantum noise and combined noise (laser noise, thermal noise, active control/readout noise, etc.) regimes, the 7 mirror design beats out the 9 mirror design in terms of geometric mean across 30-50,000 Hz:

| Detector                             | Quantum noise | Combined noise |
| ------------------------------------ | ------------: | -------------: |
| Voyager                              |         6.482 |          6.906 |
| Original Zoo Broadband (`sol00`)     |         5.855 |          6.638 |
| Controlled Zoo Broadband (9 mirrors) |         5.692 |          8.300 |
| **P7b (7 mirrors)**                  |     **5.163** |      **6.044** |

{{< figure src=`assets/zoo-noise-comparison.svg` alt=`Free-mirror quantum strain noise above and controlled combined strain noise below for Voyager, Zoo Broadband, and P7b` width="600" caption=`Figure 12. Top: With the mirrors free to move, P7b’s quantum strain noise is 46% lower than Zoo Broadband’s near 43 Hz. Bottom: With feedback control and other noise sources included, P7b’s strain noise at 30 Hz is about one-sixth of Zoo Broadband’s.` >}}

## Other Findings

Because I spent so much time learning about interferometry, I though it'd be fun to approach one more problem as well.

### Designing better beams

>Note: I certainly did not become an expert over one week of studying, so I am pretty out of my depth with this more ambitious excursion. Interested readers can refer to this AI-generated [report](https://github.com/hasithv/gw-interferometry/blob/main/reports/beams.pdf) for more details.

Optical beams in GW detectors are extremely sensitive measurements of length, so all sources of noise need to be taken into account. One such source of noise is the thermal motion of atoms on the mirror surface. At the scales of LIGO which can measure differences of 1e-19 meters, a single angstrom of displacement can be catastrophic.

To be more formal, a beam measures a weighted average of surface displacements $u(\mathbf{r},t)$ on a mirror:
$$ x_{\mathrm{meas}}(t) =\int w(\mathbf r)\,u(\mathbf r,t)\,dA, \qquad w(\mathbf r)=\frac{I(\mathbf r)}{P}, \qquad \int w\,dA=1, $$
where $I$ is beam intensity. For small surface regions that fluctuate independently with equal strength according to Brownian motion,
$$ S_{x,\mathrm{thermal}} \propto \int w(\mathbf r)^2\,dA =\frac{1}{A_{\mathrm{eff}}}. $$
Consequently,
$$ \sqrt{S_{x,\mathrm{thermal}}} \propto \frac{1}{\sqrt{A_{\mathrm{eff}}}}.$$
So, on a LIGO-like setup, I wanted to see if Astra can put together an interesting beam design:

{{< figure src=`assets/arm-beams/arm-and-spots-clean.svg` alt=`Light paths in a two-arm detector and the simulated input and end beam spots` width="526" caption=`Figure 13. Light enters each arm through the input mirror and reflects off the end mirror. The simulated spots below show how the Gaussian and C5 beams spread light across each mirror.` >}}

Astra approached this problem drawing upon the recent works of:

- [Bondarescu, Kogan & Chen (2008)](https://arxiv.org/abs/0806.2254): Proposed a conical mirror design
- [Poplavskiy et al. (2020)](https://arxiv.org/abs/2005.02033): Developed a method for designing asymmetric optical cavities with differently shaped input and end mirrors.
- [Tao, Capocasa & Barsuglia (2026)](https://arxiv.org/abs/2610.07965): Proposed an annular beam
- [Sun et al. (2026) — LIGO A♯](https://arxiv.org/abs/2608.11673): Upgrade plan for LIGO featuring 45 cm diameter mirrors, 105 kg test masses, and 1.5 MW of circulating arm power. Used as a physical limitations guide.
- [Pierro et al. (2007)](https://arxiv.org/abs/0707.0579): Derived theoretical lower bounds on thermal noise achievable through beam shaping.

Astra proposed a really interesting asymmetric beam design. Essentially,  the end mirror usually contributes more coating thermal noise, while the input mirror is more sensitive to beam correction errors. Thus, it is a good idea to allocate more beam area to the noisier end mirror while making the input mirror's beam more concentrated to properly deflect the beam.

Compared to a standard Gaussian beam the specs for Astra's new beam (dubbed C5) are:

| Property                         |      Standard Gaussian | Asymmetric broad beam (C5) |
| -------------------------------- | ---------------------: | -------------------------: |
| Input beam equivalent radius     |                53.0 mm |                   132.1 mm |
| End beam equivalent radius       |                62.0 mm |                   160.5 mm |
| Input effective area             |                 88 cm² |                    548 cm² |
| End effective area               |                121 cm² |                    810 cm² |
| Coating Brownian noise at 100 Hz | \(1.39\times10^{-24}\) |     \(4.43\times10^{-25}\) |
| Total strain noise at 100 Hz     | \(1.75\times10^{-24}\) |     \(9.07\times10^{-25}\) |
| Required laser power             |                222.5 W |                    304.9 W |
| BNS detection range              |              439.4 Mpc |                  698.7 Mpc |

Given the same laser budget between C5, a simulated A# optimistic design (which uses a better simulated coating than C5 + a Gaussian beam), a conical beam design, and an annular beam design, we see that C5 beats out other beams in the 30-300Hz range, which corresponds to when binary neutron stars (BNS) are in the middle of their spiral towards each other.

{{< figure src=`assets/arm-beams/asd-laser-limit-clean.svg` alt=`Simulated strain noise and the 30-300 Hz band under a common laser power limit` width="640" caption=`Figure 14. The spike at ~725Hz is known as a violin spike! The strings holding up the mirrors' resonant frequency is around there, so small driving forces get amplified a lot in that range. Interferometry is quite cool.` >}}

The main limitations with this asymmetric design is that it requires a lot of mirror control to be able to produce the required beam shape, and it is also more prone to alignment errors. When the tilt of the mirror is not perfect, then we require a stronger beam power to account for the light lost to misalignment. The conical beam is especially susceptible to this, whereas gaussian and ring beams can be very resistant.

{{< figure src=`assets/beam-tilt-comparison.png` alt=`Beam design comparison under mirror tilt` width="446" caption=`Figure 15. Laser power needed to maintain 1 MW per arm as the mirrors tilt in opposite directions. The conical beam reaches the 340 W limit at 1.53 nrad per mirror and C5 at 3.59 nrad.` >}}

If this C5 beam is physically realizable, it could be a good compromise between the conical and corrected ring beams given that we can remain under 3.5 nrads of tilt per mirror.

## Conclusion

The most interesting part of these 'virtual playgrounds' for LLMs is that it allows me--a non-expert in interferometry and systems research--to learn way more through the failures and successes of the LLM's experiments than I would have all by myself. And if someone with only an undergrad degree in physics could play around with Astra for a week and come up with, at the very least, somewhat interesting findings, then an expert would be far more productive.

I'm not claiming that physics will get automated soon nor that theorists are no longer necessary, but rather I am celebrating that the fields in which we worked hard to build up fast verification methods can now benefit from advances in LLMs as well. It goes without saying, but experimental physics is still extremely far from being automated simply due to the infinite complexities of the real world. And as for theoretical physics, I saw firsthand how many magnitudes better Astra performed when I held a more intuitive understand of the theory myself and was able to guide its approach to the results I wanted. We will begin to see so many more connections from different fields and theoretical insights than we have ever before.

Another idea worth pursuing is that scientific domains could help improve AI. Trying to reverse engineer a system as complex as a GW detector--or really any experimental setup or physical phenomena--would make for an excellent RL environment to build general reasoning and mathematical skills. A model that is able to approach problems as a physicist will surely gain useful skills beyond what is found in code or mathematics since physics heavily requires tuning a continuous feedback loop between theory and experiments.

I'm feeling very confident that the more verifiable fields of physics  will have their [Jacobian Conjecture moment](https://x.com/__alpoge__/status/2079028340955197566?) soon, and it's extremely exciting to have a chance to witness it! I myself will perhaps be trying to dive back into computational materials science research--something I didn't think I would get back into after I pivoted towards AI research--to see if AI can unlock new, significant discoveries that advance our understanding of solid state physics.
