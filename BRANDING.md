# VANTAFRONT — Brand direction

This branch is the VANTAFRONT rebrand and visual-development workspace.

## Identity
- Name: VANTAFRONT
- Genre presentation: cinematic sci-fi action
- Tone: industrial, atmospheric, bold and readable
- Primary palette: charcoal, graphite, ember orange and warm white
- Accent use: orange for focus, selected states, key highlights and navigation cues; never flood the whole screen with orange
- Typography: retain the existing display/body font system until a tested replacement is ready
- Public-facing product and export name: VANTAFRONT
- Studio/publisher label in desktop metadata: VANTAFRONT

## Visual direction
- Main menu: cinematic 3D environment, strong title hierarchy, restrained motion, clear navigation cards
- Menus: high contrast, compact spacing, consistent button states, readable on desktop and mobile
- Environments: distinct visual identities, stronger environmental storytelling, coherent material/lighting language, readable navigation and performance-aware detail
- Loading and session presentation: location identity, clean transitions, concise status information
- Brand assets: custom geometric V insignia, charcoal surfaces and ember highlights

## Technical naming and compatibility
- Desktop executable names and Android display names use VANTAFRONT.
- The Android application ID remains the inherited io.github.lunavael_studios.ionfall for now. Changing an application ID creates a separate Android app identity and can prevent existing installations from updating; migrate it only with a deliberate package-identity and store plan.
- Internal namespaces, plugin paths, resource paths, native-library names and inherited identifiers remain unchanged until a tested migration is justified.
- Build metadata and compatibility identifiers must not be confused with the public product name.

## Implementation rules
- Work on ionfall-custom; keep main untouched.
- Preserve original third-party notices and the repository's MIT license.
- Do not replace internal code identifiers, plugin paths, asset filenames or upstream attribution merely because they contain the original project name.
- Make changes in small commits and validate scenes/resources before broad map or feature edits.
- Prioritize visual identity without changing existing systems unless specifically requested.
