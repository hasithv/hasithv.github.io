+++
title = "Understanding and Improving Gravitational-Wave Detectors with AI"
date = 2026-12-27T00:00:00-06:00
author = "Hasith Vattikuti"
categories = ["Research"]
tags = ["physics", "gravitational waves", "interferometry", "AI"]
draft = false
showtoc = true
math = true
summary = "Using AI and numerical simulations to understand the Zoo Broadband detector, simplify its optical network, and explore asymmetric beam designs."
thumbnail = "assets/zoo-layout.svg"
+++

>This post is about how I used Astra 6.3 to understand, design, and propose improvements in gravitational wave detectors. The work was heavily AI driven and anyone interested in the finer details can refer to [this repo](https://github.com/hasithv/gw-interferometry) put together by Astra.

Frontier models are great research partners--especially when given the ability to quickly verify and iterate on ideas. Coming from a background in physics, this makes perfect sense to me as a world with an abundance of experimental resources plus an intelligent experimenter creates the perfect environment for breakthroughs.

Even when I started working at TogetherAI to learn more about systems research, I've encountered just how crucial a fast verification loop was while optimizing SciML models with [Together Compiler](https://arxiv.org/abs/2611.14681v1), as well as in my day-to-day work, where I found that simulating model deployments can unlock new axes of scaling in designing new routing policies, schedulers, deployment configurations, etc. And I'm definitely not the only person who has realized this! After all, AI's success in code and math is almost entirely credited to the existence of compilers and Lean, which allow for fast verification of LLM output.

However, I've always felt that physics has been underrepresented on the stage of fields that AI excels at. One reason for this is that, at its heart, physics is an experimental field whose progress is ultimately measured by agreement between theory and nature. Nothing can, and definitely should not, sidestep this philosophy. Yet, much can still be learned by treating numerical simulations as our laboratory, and I conjecture that what's quick-to-verify and entirely virtual can be tokenmaxxed by LLMs.

## Gravitational Wave Detectors

One idea for an AI + Physics proving ground came to me at a [NeurIPS workshop talk](https://neurips.cc/virtual/2026/loc/sydney/workshop/137492), where [Mario Krenn](https://mariokrenn.wordpress.com/) with the [LIGO](https://www.ligo.caltech.edu/) team presented a [zoo](https://github.com/artificial-scientist-lab/GWDetectorZoo) of interesting ML-generated gravitational wave (GW) detector designs that often outperformed human-generated baselines in simulation. The presenter pointed out one particular design that his team found perplexing.

{{< figure src="assets/zoo-layout.svg" width="520" alt="Zoo Broadband with M6 between the two arms and the filter network" caption=`Our two-pump reconstruction of Zoo Broadband. M6 sits between the two 4 km arms and the 3 km filter network. S marks the squeezed input. Adapted from [Krenn, Drori & Adhikari, Fig. 4(a)](https://doi.org/10.1103/PhysRevX.15.021012)` >}}

This detector, meant to be sensitive to GWs on a wide spectrum of frequencies, deviates a lot from the standard [homodyne](https://pmc.ncbi.nlm.nih.gov/articles/PMC5256003/pdf/41114_2016_Article_5.pdf) interferometer, outperforms human designs, and apparently heavily relies on a mirror that reflects only ~6.5% of light back to the arms (even tuning this up just to 7% doubles quantum noise at 30Hz).

Since these designs were generated and tested in simulation, unraveling the mystery of the zoo broadband detector presented itself as a perfect target for Astra 6.3

## Theoretical Analysis of the Network

>This is an overview, but more details can be found in this AI-generated [report](https://github.com/hasithv/gw-interferometry/blob/main/reports/broadband.pdf)

After a week prompting and grinding [interferometry physics](https://pmc.ncbi.nlm.nih.gov/articles/PMC5256003/pdf/41114_2016_Article_5.pdf), Astra was able to present this very satisfying tale of geometric sums and linear systems to explain the mechanisms of the optical network (mostly for a technical audience, but I will try my best to get the point across of the cool things that Astra tried):

**Explanation**

The original detector in the paper's figure is configured such that the two sources of noise--direct quantum noise in the signal and the noise from mirror motion--cancel each other out.
$$y_{\text{noise}} = d + \frac{C F}{Z +K} \approx 0$$
$$
x = \frac{F}{Z+K}
$$
The authors suggests that M6 contributes to a weak optical spring effect (complete spring effect captured by $K$) that arises from the low amount of reflected light sent back to the arms. 

{{< disclosure "Including the gravitational-wave signal in the readout" >}}
While it isn't too crucial for the problem we are studying, the full readout which includes the GW signal looks like
$$y_{\text{readout}} = H(f)h(f) + y_{\text{noise}}(f),$$
where

$$
Hh = \left( d_{h} + \frac{C F_{h}}{Z + K} \right)h
$$
is the readout we get from a direct GW signal that produces an arm differential and propagates to the readout, as well as the associated induced mirror motion with radiation pressure.
{{< /disclosure >}}

So we ask, "what exact configurations in the detector allow for such an alignment with a weak optical spring"?

{{< figure src="assets/zoo-cancellation.svg" alt="At 30 Hz the direct and motion-induced responses nearly cancel at 6.57% M6 reflectivity and leave a larger residual at 7%" width="465" caption=`At 30 Hz, one fluctuation reaches the readout directly (blue) and through mirror motion (teal). Raising M6’s power reflectivity from 6.57% to 7% increases their residual from 0.772 to 4.397 in units of $10^{-25}/\sqrt{\mathrm{Hz}}$. Only the orange traces are magnified 15-fold.` >}}

To answer this, we need to isolate the effects of M6, which we can reasonably suspect to be a key player here. We begin by abstracting away the arms side of the network as just one mirror whose only degree of freedom is the difference between arm lengths: $x = L_{X} - L_{Y}.$

{{< figure src="assets/zoo-condensed.svg" width="480" alt="Two arms moving oppositely reduce to one effective mirror A on the arm side of M6" caption=`The X arm lengthens as Y shortens. We represent the arm optics by one effective reflector $A$ and retain the differential motion $x=\delta L_X-\delta L_Y$. M6 stays separate.` >}}

To do this, we need to treat each path that incoming light could possibly take to exit the arm network as a sum in an infinite series, and the final sum will be the 'effective reflected light'. The new 'effective mirror' that replaces the arms is governed by the reflection amplitude multiplier
$$
A=\frac{\gamma - q}{\gamma + q}
$$
where $q$ describes an optical fluctuation in the arms (along with an optical loss term), and $\gamma$ is the effective escape width of the arms (a parameter that determines how fast an electric field 'leaks' out).
$$\gamma = \frac{\gamma_{X} + R \gamma_{Y}}{T}, \quad q=if +\delta$$
And $R$ and $T$ are the reflection and transmission coefficients of the beam splitter BS1. So, an incoming field $E(f)$ from the M6 mirror going to the arms would be reflected back with $A E(f)$. To understand the dependence on $f$ and $\gamma$ better, ignoring optical losses $\delta$, we note that

| Frequency    | Reflection $A$ |
| ------------ | -------------- |
| $f\ll\gamma$ | $\approx 1$    |
| $f=\gamma$   | $-i$           |
| $f\gg\gamma$ | $\approx-1$    |

Furthering this line of reasoning, we can also combine the arms and M6 into one module. To show an explicit example since this is easy enough, given an M6 reflection coefficient $r$, an incoming field from M6 headed towards the arms with amplitude $E_{0}$, we get a geometric series like
$$ E_{\mathrm{total}} =E_{0}\left[1+rA+(rA)^2+\cdots\right] = \frac{E_{0}}{1-rA} $$
where each term represents a different number of bounces off between M6 and the arms: 

{{< figure src="assets/zoo-visits.svg" width="460" alt="Successive visits to the arms, with light transmitted and reflected at every encounter with M6" caption=`From top to bottom, M6 reflects part of the incident field immediately (gray). Each return from the arms (teal) splits again, sending a fraction back toward the arms (blue) and the rest toward the filter, neglecting loss.` >}}

| Visit | Field arriving at arms |
| ----- | ---------------------- |
| 1     | $E_0$                  |
| 2     | $rAE_0$                |
| 3     | $(rA)^2E_0$            |
| 4     | $(rA)^3E_0$            |

Taking into account the one immediate reflection off of M6 and the transmission coefficient of M6, $t=i\sqrt{1-|r|^2}$, to make the arms and M6 one module, we find that the reflection coefficient for an incident field on M6 headed going from the filter towards the arms is
$$A_o= \underbrace{r^*}_{\text{Prompt reflection}} + \underbrace{\frac{t^2A}{1-rA}}_{\text{Repeated reflections}}.$$
Without optical losses, we observe that $|A_{o}|^2=1$ independently of $r$, but this doesn't mean that the reflectivity of M6 has no effect on the optical response of the arms and M6. A more illuminating way to rewrite $A_{o}$ is 
$$
A_{o} = e^{-2i\nu} \left(1 - \frac{2\mathrm{Re}(W)}{(\delta + \mathrm{Re}(W)) + i(f + \mathrm{Im}(W))}\right)
$$
Where $W = \gamma (1-r)/(1+r)$ and  $\nu = \arg(1+r)$. We assumed $\gamma$ to due to a resonant tuning assumption (details in the repo), but $W$ is generally complex as M6 introduces an additional reflection phase. This form allows us to see that $A_{o}$ is broken down into a frequency-independent (prompt reflection) response as well as a frequency dependent resonant response that is associated with light stored in the effective optical cavity that the combined arms and M6 module are represented as. 

Further, we note that the real part of $W$ contributes to the escape bandwidth and internal decay away from the resonant response, whereas the imaginary part determines the resonant frequency of the response (at frequency $f_{res} = -\mathrm{Im}(W)$, we get the strongest reinforcements from the resonance term). 

In a more technical, but also more illuminating light, if we take the magnitude squared of the resonant contribution and neglecting optical losses, we obtain
$$ |H_{\mathrm{res}}(f)|^2= \frac{4}{1+\left( \frac{f+\operatorname{Im}(W)}{\operatorname{Re}(W)} \right)^2}, $$
and we recognize this as a Lorentzian centered at $-\operatorname{Im}(W)$, with a half width at half maximum of $\operatorname{Re}(W)$.

{{< figure src="assets/zoo-resonance.svg" width="520" alt="M6 broadens the signal mode and shortens its field decay time from 566 to 337 microseconds" caption=`With M6, the signal mode broadens and its field decay time falls from 566 to 337 µs. The dots mark half power on the left and $1/e$ of the initial field on the right. Both plots are normalized and neglect internal loss.` >}}

The most important takeaway is that $W$ sets both the resonant frequency and also the internal field storage time. And $W$ itself is controlled directly by M6, recall that
$$
W = \gamma \frac{1-r}{1+r}.
$$
Thus, it is a good candidate to study in order to explain the network's sensitivity to M6.

Now, the missing piece to fully connect the field incoming to the M6 and arms network, $v$, to the outgoing field, $u$, is accounting for the radiation pressure and various optical/mechanical couplings between mirror motion and incoming fields:

- $L_o(f)$, the radiation-pressure force generated by an incident optical fluctuation, $v$, from the filter side
- $a_o(f)$, the outgoing optical field generated by a differential arm displacement, $x$
- $K_o(f)$, the optical rigidity generated by the module

We derive their relationship as
$$ \begin{bmatrix} u\\ F_{o} \end{bmatrix} = \begin{bmatrix} A_o & a_o\\ L_o & -K_o \end{bmatrix} \begin{bmatrix} v\\ x \end{bmatrix} $$
where
$$ D(f)=\frac{\sqrt{J\operatorname{Re}(W)/(kc)}}{q+W} $$
$$ \begin{aligned} L_o&=-ie^{-i(\alpha+\nu)}D\\[4pt] a_o&=-kc\,e^{i(\alpha-\nu)}D \end{aligned} $$
$$ K_o= \frac{J\operatorname{Im}(W)} {(q+\operatorname{Re}(W))^2+ \operatorname{Im}(W)^2}, $$
and $J$ is an optomechanical coupling strength parameter and $\alpha$ the phase of the stored carrier.

From here, we can determine that the effective outgoing field (i.e. all that we care about from M6+arms) is
$$ u= \underbrace{A_ov}_{\text{Direct reflection}} + \underbrace{\frac{a_oL_ov}{Z+K_o}}_{\text{Motion-induced reflection}}, $$
where we see how there is one term that comes directly from a reflection, and the other term is fluctuations from radiation-pressure induced motion. Their dependences on $W$ can be shown to be 
$$ A_o=e^{-2i\nu}\frac{q-W^*}{q+W}, $$
$$ a_oL_o= ie^{-2i\nu} \frac{J\operatorname{Re}(W)}{(q+W)^2}.$$
And the effects of the rest of the network are very straightforward, but tedious, linear manipulations of $u$ and an additional feedback field on $v$. After computing all those effects, we get the final readout expression of the noise that $u$ produces:
$$ y_{\mathrm{noise}}(f) = \underbrace{d}_{\text{Direct}} + \underbrace{\frac{CF}{Z+K}}_{\text{Motion-induced}}, $$
where $d, CF, K$ are all simple modifications of our previous $A_{o}v, a_{o}L_{o}v, K_{o}$, respectively.  We want to minimize the noise amplitude $|y_{\text{noise}}(f)|$ as much as possible for a clear reading of the GW signal. We measure this noise explicitly as Amplitude Spectral Density (ASD) in plots like the following (except the amplitude is normalized according to the amplitude of an incoming GW, known as strain units that tell us how much less noise there is relative to a GW signal at a specific frequency):

{{< figure src="assets/ligo-hanford-asd.svg" alt="Measured strain noise at LIGO Hanford from 10 to 2,000 Hz" width="495" caption=`[Calibrated O3b data from Evan Goetz, LIGO-G2100674](https://dcc.ligo.org/LIGO-G2100674/public)` >}}

Now, here is where the framework we develop pays off: given that all terms in $y_{noise}$ stem directly from the response matrix
$$ \begin{bmatrix} u\\ F_{o} \end{bmatrix} = \begin{bmatrix} A_o & a_o\\ L_o & -K_o \end{bmatrix} \begin{bmatrix} v\\ x \end{bmatrix}, $$
note how all four entires of our response matrix , including the optical spring, are able to expressed in terms of W, which in turn is a simple function of $\gamma$ and $r$. Thus, modifications to the arms+M6 network can be repaired by solving for a new $r'$ and $\gamma'$ while holding $W$ constant.
$$
r' = \frac{\gamma' - W}{\gamma'+W}
$$
Since both $r'$ and $\gamma'$ are determined by physical mirror/beamsplitter characteristics, this establishes a family of distinct configurations that all share the same optical resonance. 

To preserve the complete optomechanical response, $y_{\text{noise}}$, we only need to add constraints to preserve the additional $W, J,$ and $\delta$ terms as well. And finally, to account for the light that returning from the filter network, we also tune the phase shifts in the optical network surrounding the arms and M6 (also computed analytically, but omitted to save space).

## Tuning M6

Now, we verify our hypothesis that optical resonance, $W$, can be used to explain network response to modifications. First, we note how increasing the reflectivity of M6 changes $W$ and blows up the quantum noise at 30Hz (which is the heuristic we will be using here)

| M6 reflectivity |           $W$ (Hz) | Quantum noise at 30 Hz |
| --------------: | -------------------: | ---------------------: |
| 6.6% (original) |    $472.76+24.66i$ |                  2.602 |
|              7% |    $481.10+26.02i$ |                  5.055 |
|           31.7% |   $979.09+153.44i$ |                176.919 |
|             88% | $2735.30+4065.11i$ |                900.526 |

Recall the authors of the original paper suggest that the light reflected light produces a weak optical spring effect. If this were the sole explanation, then we should be able to increase the original detector's M6 reflection from 6.6% reflectivity to 15%, and restoring the resonance of the spring through manipulation of mirror phases and transmissions should repair the quantum noise. But we find that this is a pretty weak argument since multiple different ways of restore resonance don't admit a fix:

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

{{< figure-pair left="assets/zoo-m6-repair.svg" leftAlt="Simulated quantum strain spectra before and after changing M6 to 15%, with the repaired spectrum’s fractional deviation below" right="assets/zoo-m6-sweep.svg" rightAlt="Quantum strain ASD at 30 Hz for changes to M6 alone and with analytical compensation" caption="Left: Original and repaired spectra after changing M6 to 15% reflectivity; the lower panel shows their fractional deviation. Right: quantum strain ASD at 30Hz across multiple M6 reflectivities, with and without repair." >}}

## Simplifying and Improving the Detector

The analytic understanding of the network was so elegant, in fact, that Astra was able to further relax the constraint that $\gamma$ is real to reformulate $W$ such that we can entirely remove M6 by adjusting BS1/M2 transmissions (full derivation in repo)! And, again, the repaired network behaves almost exactly like the original one

{{< figure src="assets/zoo-no-m6-asd.svg" alt="Simulated quantum ASD before and after removing M6 and retuning the eight-mirror layout" width="526" caption=`Removing M6 alone (orange) raises the quantum noise at 30 Hz by a factor of 11. After retuning (dashed teal), the eight-mirror detector matches Zoo Broadband to within 0.1% across 30–5,000 Hz.` >}}

I wanted to see how simple and performant of a design Astra could develop from these findings, and it came up with a new detector design with 2 less mirrors that actually out performed the original zoo broadband detector. No ML algorithm required!

{{< figure src="assets/zoo-seven-layout.svg" alt="P7b seven-mirror layout with one split pump, two 4 km arms and a 3 km filter" width="526" caption=`In P7b, a single laser feeds both 4 km arms. The signal leaves BS1 without passing through M6, and two mirrors (M7 and M8) form the 3 km filter. The local oscillator (LO) provides the reference beam for the readout.` >}}

Across both quantum noise and combined noise (laser noise, seismic activity, etc.) regimes, the 7 mirror design beats out the 9 mirror design in terms of geometric mean across 30-50,000 Hz:

| Detector                             | Quantum noise | Combined noise |
| ------------------------------------ | ------------: | -------------: |
| Voyager                              |         6.482 |          6.906 |
| Original Zoo Broadband (`sol00`)     |         5.855 |          6.638 |
| Controlled Zoo Broadband (9 mirrors) |         5.692 |          8.300 |
| **P7b (7 mirrors)**                  |     **5.163** |      **6.044** |

{{< figure src="assets/zoo-noise-comparison.svg" alt="Free-mirror quantum strain noise above and controlled combined strain noise below for Voyager, Zoo Broadband, and P7b" width="600" caption=`Top: With the mirrors free to move, P7b’s quantum strain noise is 46% lower than Zoo Broadband’s near 43 Hz. Bottom: With feedback control and other noise sources included, P7b’s strain noise at 30 Hz is about one-sixth of Zoo Broadband’s.` >}}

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

{{< figure src="assets/arm-beams/arm-and-spots-clean.svg" alt="Light paths in a two-arm detector and the simulated input and end beam spots" width="526" >}}

Astra approached this problem drawing upon the recent works of:

- [Bondarescu, Kogan & Chen (2008)](https://arxiv.org/abs/0806.2254): Proposed a conical mirror design
- [Poplavskiy et al. (2020)](https://arxiv.org/abs/2005.02033): Developed a method for designing asymmetric optical cavities with differently shaped input and end mirrors.
- [Tao, Capocasa & Barsuglia (2026)](https://arxiv.org/abs/2610.07965): Proposed an annular beam
- [Sun et al. (2026) — LIGO A♯](https://arxiv.org/abs/2608.11673): Upgrade plan for LIGO featuring 45 cm diameter mirrors, 105 kg test masses, and 1.5 MW of circulating arm power. Used as a physical limitations guide.
- [Pierro et al. (2007)](https://arxiv.org/abs/0707.0579): Derived theoretical lower bounds on thermal noise achievable through beam shaping.

Astra proposed a really interesting asymmetric beam design. Essentially,  the end mirror usually contributes more coating thermal noise, while the input mirror is more sensitive to beam correction errors. Thus, it is a good idea to allocate more beam area to the noisier end mirror while making the input mirror's beam more concentrated to properly deflect the beam.

Compared to a standard Gaussian beam the specs for Astra's new beam (dubbed C5) are:

|Property|Standard Gaussian|Asymmetric broad beam (C5)|
|---|--:|--:|
|Input beam equivalent radius|53.0 mm|132.1 mm|
|End beam equivalent radius|62.0 mm|160.5 mm|
|Input effective area|88 cm²|548 cm²|
|End effective area|121 cm²|810 cm²|
|Coating Brownian noise at 100 Hz|\(1.39\times10^{-24}\)|\(4.43\times10^{-25}\)|
|Total strain noise at 100 Hz|\(1.75\times10^{-24}\)|\(9.07\times10^{-25}\)|
|Required laser power|222.5 W|304.9 W|
|BNS detection range|439.4 Mpc|698.7 Mpc|

Given the same laser budget between C5, a simulated A# optimistic design (which uses a better simulated coating than C5 + a Gaussian beam), a conical beam design, and an annular beam design, we see that C5 beats out other beams in the 30-300Hz range, which corresponds to when binary neutron stars (BNS) are in the middle of their spiral towards each other.

{{< figure src="assets/arm-beams/asd-laser-limit-clean.svg" alt="Simulated strain noise and the 30-300 Hz band under a common laser power limit" width="640" caption=`The spike at ~725Hz is known as a violin spike! The strings holding up the mirrors' resonant frequency is around there, so small driving forces get amplified a lot in that range. Interferometry is quite cool.` >}}

The main limitations with this asymmetric design is that it requires a lot of mirror control to be able to produce the required beam shape, and it is also more prone to alignment errors. When the tilt of the mirror is not perfect, then we require a stronger beam power to account for the light lost to misalignment. The conical beam is especially susceptible to this, whereas gaussian and ring beams can be very resistant.

{{< figure src="assets/beam-tilt-comparison.png" alt="Beam design comparison under mirror tilt" width="446" >}}

If this C5 beam is physically realizable, it could be a good compromise between the conical and corrected ring beams given that we can remain under 3.5 nrads of tilt per mirror.

## Conclusion

The most interesting part of these 'virtual playgrounds' for LLMs is that it allows me--a non-expert in interferometry and systems research--to learn way more through the failures and successes of the LLM's experiments than I would have all by myself. And if someone with only an undergrad degree in physics could play around with Astra for a week and come up with, at the very least, somewhat interesting findings, then an expert would be far more productive.

I'm not claiming that physics will get automated soon nor that theorists are no longer necessary, but rather I am celebrating that the fields in which we worked hard to build up fast verification methods can now benefit from advances in LLMs as well. It goes without saying, but experimental physics is still extremely far from being automated simply due to the infinite complexities of the real world. And as for theoretical physics, I saw firsthand how many magnitudes better Astra performed when I held a more intuitive understand of the theory myself and was able to guide its approach to the results I wanted. We will begin to see so many more connections from different fields and theoretical insights than we have ever before.

Another idea worth pursuing is that scientific domains could help improve AI. Trying to reverse engineer a system as complex as a GW detector--or really any experimental setup or physical phenomena--would make for an excellent RL environment to build general reasoning and mathematical skills. A model that is able to approach problems as a physicist will surely gain useful skills beyond what is found in code or mathematics since physics heavily requires tuning a continuous feedback loop between theory and experiments.

I'm feeling very confident that the more verifiable fields of physics  will have their [Jacobian Conjecture moment](https://x.com/__alpoge__/status/2079028340955197566?) soon, and it's extremely exciting to have a chance to witness it! I myself will perhaps be trying to dive back into computational materials science research--something I didn't think I would get back into after I pivoted towards AI research--to see if AI can unlock new, significant discoveries that advance our understanding of solid state physics.
