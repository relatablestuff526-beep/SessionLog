import Foundation

struct KnowledgeArticle: Identifiable, Equatable {
    let id: String
    let title: String
    let category: String
    let summary: String
    let body: String
    let keyPoints: [String]
    let uncertaintyNote: String
    let jurisdictionAndDate: String
}

/// Curated offline educational encyclopedia covering harm-reduction and neutral cannabis science.
/// Does not encourage consumption, recommend products/doses, or provide medical diagnoses.
enum KnowledgeRepository {
    static let categories: [String] = [
        "All", "Foundations", "Biology", "Health & Safety", "Interactions & Law"
    ]

    static let articles: [KnowledgeArticle] = [
        KnowledgeArticle(
            id: "terminology",
            title: "Cannabis Terminology",
            category: "Foundations",
            summary: "Plain-language definitions for common botanical and chemical terms.",
            body: "Cannabis refers to a genus of flowering plants containing over 100 identified cannabinoids and terpenes. Common terms include flower (dried plant material), concentrates (extracted cannabinoids), cannabinoids (active compounds such as THC and CBD), and bioavailability (how much of a substance enters circulation).",
            keyPoints: [
                "Cannabinoids are chemical compounds that interact with body receptors.",
                "Product labels and marketing terms are not standardized across all regions.",
                "Potency refers to concentration, not a guarantee of predictable subjective experience."
            ],
            uncertaintyNote: "Informal terms and cultivar names vary widely and do not reliably indicate chemical composition.",
            jurisdictionAndDate: "General Educational Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "thc",
            title: "THC Explanations",
            category: "Foundations",
            summary: "Overview of delta-9-tetrahydrocannabinol (THC) and its primary effects.",
            body: "Delta-9-THC is the primary psychoactive cannabinoid in cannabis. It acts as a partial agonist at CB1 receptors in the central nervous system, influencing perception, short-term memory, heart rate, coordination, and mood.",
            keyPoints: [
                "Effects vary substantially by individual physiology, tolerance, and setting.",
                "Higher THC concentrations are associated with higher rates of acute anxiety or discomfort.",
                "Impairment of reaction time and coordination can outlast subjective feelings of intoxication."
            ],
            uncertaintyNote: "Individual responses to identical THC amounts remain difficult to predict scientifically.",
            jurisdictionAndDate: "General Educational Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "cbd",
            title: "CBD Explanations",
            category: "Foundations",
            summary: "Overview of cannabidiol (CBD) and how it differs from THC.",
            body: "Cannabidiol (CBD) is a non-intoxicating cannabinoid. Unlike THC, it does not directly activate CB1 receptors in the same way and does not produce classic intoxication. Prescription-grade purified CBD has specific approved medical uses, whereas over-the-counter products vary widely in purity.",
            keyPoints: [
                "CBD is not intoxicating, though it can still cause drowsiness or gastrointestinal effects.",
                "CBD can inhibit liver enzymes (CYP450) and alter levels of certain prescription medications.",
                "Unregulated retail CBD products have frequently shown mislabeled cannabinoid content in independent tests."
            ],
            uncertaintyNote: "Evidence for many non-prescription wellness claims about CBD remains preliminary or mixed.",
            jurisdictionAndDate: "General Educational Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "ecs",
            title: "Endocannabinoid System",
            category: "Biology",
            summary: "How the body's internal signaling network interacts with cannabinoids.",
            body: "The endocannabinoid system (ECS) is a cell-signaling network consisting of endogenous ligands (such as anandamide and 2-AG), receptors (primarily CB1 in the brain/nervous system and CB2 in immune tissues), and metabolic enzymes. It helps regulate sleep, mood, appetite, and stress response.",
            keyPoints: [
                "CB1 receptors are densely concentrated in areas governing memory, motor control, and emotion.",
                "Repeated external CB1 activation can temporarily downregulate receptor sensitivity.",
                "The ECS functions naturally without external cannabinoids."
            ],
            uncertaintyNote: "Research into long-term receptor adaptation and individual genetic differences in ECS signaling is ongoing.",
            jurisdictionAndDate: "General Educational Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "adolescent-brain",
            title: "Cannabis & Adolescent Brain Development",
            category: "Health & Safety",
            summary: "Why developing brains are more vulnerable to regular cannabis exposure.",
            body: "Human brain maturation—especially in the prefrontal cortex responsible for executive function, impulse control, and working memory—continues into the mid-20s. Epidemiological and neuroimaging studies associate frequent adolescent cannabis exposure with increased risks to attention, learning, mood stability, and later dependence.",
            keyPoints: [
                "Earlier initiation and more frequent exposure are associated with higher risk of cannabis use disorder.",
                "Developing neural circuits rely heavily on natural endocannabinoid signaling.",
                "If a young person is concerned about use or symptoms, talking with a trusted adult or healthcare professional is encouraged."
            ],
            uncertaintyNote: "Observational studies cannot always separate cannabis effects from pre-existing genetic or environmental factors, though consensus advises caution for youth.",
            jurisdictionAndDate: "Public Health Summary • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "short-term-effects",
            title: "Short-Term Effects",
            category: "Health & Safety",
            summary: "Common acute physiological and cognitive effects.",
            body: "Short-term effects may include elevated heart rate, dry mouth, reddened eyes, altered time perception, slowed reaction time, impaired short-term memory, dizziness, or anxiety. Driving or operating machinery while impaired is unsafe and illegal.",
            keyPoints: [
                "Heart rate can rise noticeably for 1–3 hours after exposure.",
                "Orthostatic hypotension (lightheadedness when standing up quickly) can occur.",
                "Cognitive and motor impairment persists even when a person feels 'mostly fine'."
            ],
            uncertaintyNote: "Onset and duration vary significantly depending on metabolism, food intake, and route of exposure.",
            jurisdictionAndDate: "General Educational Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "long-term-health",
            title: "Long-Term Health Considerations",
            category: "Health & Safety",
            summary: "Respiratory, cardiovascular, and mental-health considerations over time.",
            body: "Long-term frequent exposure—particularly via combustion or inhaled aerosols—can irritate airways and contribute to chronic bronchitis symptoms. Research is also actively examining cardiovascular risk factors, cyclic vomiting (cannabinoid hyperemesis syndrome), and mental health associations in vulnerable individuals.",
            keyPoints: [
                "Combusted smoke contains tar and respiratory irritants.",
                "Unregulated vape cartridges have been linked to acute lung injury from contaminants.",
                "Individuals with personal or family history of psychotic disorders face elevated mental-health risks."
            ],
            uncertaintyNote: "Long-term observational data for modern high-potency products is still maturing.",
            jurisdictionAndDate: "Public Health Summary • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "dependence-withdrawal",
            title: "Dependence & Withdrawal Education",
            category: "Health & Safety",
            summary: "Recognizing cannabis use disorder and common withdrawal symptoms.",
            body: "Regular cannabis exposure can lead to physiological tolerance and cannabis use disorder. Stopping or cutting back after frequent use may trigger temporary withdrawal symptoms—commonly irritability, sleep disruption, vivid dreams, reduced appetite, restlessness, or mild headaches—typically peaking within the first week and subsiding over 2–4 weeks.",
            keyPoints: [
                "Withdrawal is usually uncomfortable rather than life-threatening, though professional support helps.",
                "Sleep and appetite changes are among the most commonly reported break observations.",
                "Confidential support is available through healthcare providers and national helplines (e.g., SAMHSA 1-800-662-4357 in the US)."
            ],
            uncertaintyNote: "Duration and intensity of withdrawal vary widely based on frequency, duration, and individual factors.",
            jurisdictionAndDate: "United States Public Health Info • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "anxiety",
            title: "Cannabis-Related Anxiety Education",
            category: "Health & Safety",
            summary: "Why acute anxiety, panic, or racing thoughts can happen.",
            body: "THC can stimulate amygdala activity and temporarily increase heart rate, which some people interpret as a threat signal—triggering a feedback loop of panic, racing thoughts, or chest tightness. Grounding exercises, quiet environments, hydration, and reassurance can help during mild discomfort, while severe chest pain or breathing difficulty warrants urgent medical evaluation.",
            keyPoints: [
                "Acute panic sensations are unpleasant and should not be dismissed if physical red flags appear.",
                "Caffeine and stimulants can amplify heart-rate increases and anxiety.",
                "Tracking personal observations does not diagnose an anxiety disorder."
            ],
            uncertaintyNote: "Why some individuals experience relaxation while others experience acute anxiety at similar exposures is still being studied.",
            jurisdictionAndDate: "General Educational Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "medication-interactions",
            title: "Medication Interaction Awareness",
            category: "Interactions & Law",
            summary: "How cannabinoids can interact with prescription and over-the-counter drugs.",
            body: "Both THC and CBD are metabolized by hepatic cytochrome P450 enzymes (including CYP2C9, CYP2C19, and CYP3A4). Combining cannabinoids with blood thinners (e.g., warfarin), sedatives, certain antidepressants, heart-rhythm medications, or anti-seizure medications can alter drug blood levels or intensify drowsiness and dizziness.",
            keyPoints: [
                "Always discuss cannabis exposure openly with a prescribing clinician or pharmacist.",
                "Combining cannabis with alcohol or sedatives compounds impairment and nausea/dizziness risk.",
                "Combining cannabis with caffeine or stimulants can increase tachycardia and jitteriness."
            ],
            uncertaintyNote: "Not all drug-cannabinoid interactions have been formally studied in large clinical trials; absence of a listed interaction does not guarantee safety.",
            jurisdictionAndDate: "Clinical Pharmacology Overview • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "myths-evidence",
            title: "Cannabis Myths & Evidence",
            category: "Foundations",
            summary: "Separating common assumptions from current peer-reviewed evidence.",
            body: "Common myths include claims that cannabis cannot cause dependence, that 'natural' means risk-free, or that indica/sativa labels reliably predict sedating vs. energizing effects. Evidence shows dependence can occur, smoke irritates lungs regardless of plant origin, and chemical profiles vary far more than broad botanical labels suggest.",
            keyPoints: [
                "Myth: 'Cannabis is never addictive.' Evidence: Roughly 1 in 10 users (higher with daily or adolescent use) may develop dependence.",
                "Myth: 'Indica/Sativa labels predict exact effects.' Evidence: Lab testing shows substantial overlap in cannabinoid profiles.",
                "Myth: 'Driving slowly makes impaired driving safe.' Evidence: Reaction time and lane control remain measurably impaired."
            ],
            uncertaintyNote: "Scientific consensus evolves as larger controlled studies are published.",
            jurisdictionAndDate: "Evidence Summary • Reviewed Jan 2027"
        ),
        KnowledgeArticle(
            id: "legal-education",
            title: "General Legal Education",
            category: "Interactions & Law",
            summary: "High-level overview of legal considerations; not legal advice.",
            body: "Cannabis laws vary dramatically by country, state/province, and municipality. In the United States, federal law and state laws can differ significantly, and age limits (typically 21+ in adult-use jurisdictions), public consumption bans, workplace testing rules, and strict driving-under-the-influence (DUI) laws still apply even where possession is permitted.",
            keyPoints: [
                "Transporting cannabis across state or national borders may remain a serious offense.",
                "Driving while impaired is illegal in every US state and nearly all jurisdictions worldwide.",
                "Verify current local statutes through official government resources."
            ],
            uncertaintyNote: "Legislation and enforcement policies change frequently. This summary is educational only and is not legal advice.",
            jurisdictionAndDate: "Jurisdiction: United States (General Overview) • Last Reviewed: January 2027"
        )
    ]
}
