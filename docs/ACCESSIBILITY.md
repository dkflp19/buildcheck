# Accessibility

| Area | What BuildCheck does |
|---|---|
| Screen readers | Every icon button has a tooltip (read as its label). Champion, item and rune images are decorative next to their written names, so readers skip them; where an image stands alone it has a label. Each score is read as one sentence: "Thornmail: 52 of 100 points". |
| Text size | No fixed text sizes or fixed-height text boxes; layouts wrap. Tested at 2x text scale in `test/accessibility_test.dart`. |
| Contrast | Material 3 colour scheme from one seed colour, with light and dark themes; error text uses the theme's error colour. |
| Touch targets | Standard Material buttons, chips and list tiles (at least 48 x 48). |
| Narrow screens | Every screen is usable at 320 px wide; content is at most 640 px wide on large screens. |
| Not colour alone | The better item is marked by a border *and* named in the verdict text. |
