# Known limitations

- Supervisor acceptance of Flutter, the approved case study, Figma redesign evidence, and genuine evaluator decisions remain academic dependencies.
- Sessions written by earlier versions may reference picker caches. If a cache image has disappeared, re-import its source. Existing review ratings are retained and require reconfirmation under the current severity labels.
- Pairing currently uses a stable screenshot number within each session. Successful image-processing runs are retained for current screenshots. The first update to a legacy local session retains a backup. Recovery of missing picker files and retention of superseded redesign runs remain pending.
- The Latin OCR model is bundled. Fresh-install offline behavior and any additional script required by the case study need device verification.
- AI output validates required fields, evidence references, and normalized region bounds. The app retains suggested regions in session data. The case study still requires a live approved request and interaction testing.
- Firebase authentication and Firestore code are retained. Automatic synchronization is disabled in the local workflow.
