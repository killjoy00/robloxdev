# Catalog quality review — December 11, 2026

Scope: the retained Roblox bank, 5,033 questions across 23 categories; no content or answer-key changes in this PR. The audit is a lexical screening tool, not a factual or semantic certification. Visual/flag prompts are deliberately excluded from text-similarity matching (361 rows in the initial run), because identical text can refer to different artwork. Every row's options are checked.

Initial CI at `34bbc788156a082adf489c08039a13c0da09d5e2`: 0 exact prompt pairs, 0 conflicting-key pairs, 0 same-answer near-prompt pairs; 3 duplicate-option warnings, all on the one hashtag question below. See [build job 150269117232](https://github.com/killjoy00/robloxdev/actions/runs/48865787028/job/150269117232). The audit has since been corrected to retain punctuation in option comparisons and has synthetic regression fixtures. Re-run the full census at the corrected head before closing.

## Specific review leads

| Question ID | Finding | Proposed owner decision |
| --- | --- | --- |
| animals-easy-5 | Asks what a baby cat is called. Correct answer: A kitten. The explanation discusses puppies and lion cubs, but does not explain kittens. | Consider revising the explanation; leave the correct answer unchanged. |
| animals-easy-10 | Asks which sea creature has eight arms. Key: The octopus. The explanation itself notes that squid also have eight arms plus two longer tentacles; squid is an offered distractor. | Review ambiguous wording; consider specifying eight arms and no additional tentacles. Do not change the key automatically. |
| internetculture-easy-5 | False positive: #, ?, &, and % are four distinct options, intentionally testing punctuation. | No content change. Audit normalization corrected. |

These two substantive findings are illustrative manual review leads, not an exhaustive expert factual audit. Do not restore the 160 owner-excluded questions or change frozen Daily pools.
