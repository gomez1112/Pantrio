# Accessibility and Platform Review

Pantrio’s interface is intended to remain fully useful with Dynamic Type, VoiceOver, keyboard navigation, reduced motion, increased contrast, and platform-standard input methods.

## Shared principles

- Use semantic colors and materials rather than hard-coded appearance assumptions.
- Use system text styles and avoid fixed text heights.
- Keep controls labeled by purpose, not only by icon.
- Provide accessibility values for quantities, dates, prices, confidence, review state, and chart selections.
- Combine visual card content into coherent VoiceOver elements where reading every decorative subview would be noisy.
- Never use color as the only indicator of expired-date, low-stock, low-confidence, or unreviewed state.
- Keep saved-date language organizational and supportive.
- Respect Reduce Motion by avoiding essential information conveyed only through animation.

## Dynamic Type

Manual entry, storage-photo review, and receipt review use forms and vertically adaptive layouts. Compact cards may grow in height rather than truncate essential item names, uncertainty explanations, or dates. Test every accessibility content-size category on iPhone and iPad.

## VoiceOver

Key review targets include:

- Home metric cards: expose metric name and formatted value together.
- Inventory rows: expose name, quantity/unit, location, status, and saved-date summary.
- Barcode scanner: announce permission state, recognized code, known/unknown product state, and repeated-scan readiness.
- Space scan capture: announce selected location, photo count, model-availability explanation, and processing stage.
- Space scan candidates: announce product, visible quantity, confidence, local match, inclusion state, and whether explicit review is complete.
- Receipt review: announce low-confidence state and whether a line will be added to inventory.
- Charts: provide a textual summary and accessible selected value rather than relying on the plot alone.
- Widgets: use concise labels that make sense outside the full app.

## Keyboard and focus

On iPad with a hardware keyboard and on Mac:

- Quick Add places focus in the item-name field.
- Space-scan candidate editing follows a predictable photo-list, candidate-list, detail-form order.
- Return submits only when required validation and review pass.
- Escape cancels sheets where appropriate.
- Tab order follows visible form order.
- Tables support row selection and standard context menus.
- Menu commands provide keyboard shortcuts for manual add, barcode scan, space scan, receipt import, shopping, and relevant export actions.
- Destructive actions require an explicit command or confirmation when they affect multiple records.

## Pointer and context menus

Inventory and shopping items expose platform-appropriate context menus. Swipe actions are supplementary on touch platforms; every swipe action must also be discoverable through a button, menu, detail screen, or keyboard command.

Storage-photo candidates use explicit include/exclude and reviewed controls rather than relying on swipe gestures.

## Charts

Each chart includes:

- A plain-language accessible summary.
- Clearly formatted currency or duration values.
- Selection support where the chart benefits from inspection.
- Labels that remain meaningful without distinguishing colors.

## Testing matrix before release

Perform manual testing on:

- Smallest supported iPhone and largest iPhone text size.
- iPad split view and Stage Manager widths.
- Mac narrow and wide windows.
- VoiceOver on iPhone and Mac.
- Full Keyboard Access on iPad.
- Keyboard-only navigation on Mac.
- Increase Contrast and Differentiate Without Color.
- Reduce Motion and Reduce Transparency.
- Light and dark appearances.
- Right-to-left layout.
- English plus every supported localization.
- Camera denied/unavailable, limited Photos access, Files import, and Foundation Models unavailable states.
- Space scans containing no food, crowded shelves, overlapping photos, low-confidence candidates, and long uncertainty text.

Use Accessibility Inspector and Xcode’s accessibility audit, then manually verify workflows because automated audits cannot determine whether generated-candidate language is understandable, whether review requirements are obvious, or whether focus order matches the task.
