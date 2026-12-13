---
name: icon-premium-ui
description: Design, review and improve iCON Store Flutter UI using premium mobile design standards, consistent branding, responsive layouts and high-performance Flutter architecture.
---

# iCON Premium UI Design System

## 1. Objective

Create a premium, distinctive and user-friendly mobile
e-commerce experience.

Use UI/UX Pro Max and Mobile Design skills when available.
Follow iCON branding and existing architecture when their
general recommendations conflict with project requirements.

Do not create generic AI-generated interfaces.

## 2. Brand Identity

Primary color: #0E3B2C
Accent color: #D7F171
Background: #FFFFFF
Surface: #F4F5F2
Primary text: #111412
Secondary text: #5F6B64
Border color: #E6E9E3
Success: #1E6B3A

These are the values the application already ships,
defined in `lib/theme/app_tokens.dart`. That file is the
source of truth; this list mirrors it.

Preserve the existing brand identity.
Do not introduce new brand hex values.

Use pure white page backgrounds.
Use pastel colors selectively for discovery categories.
Avoid excessive gradients, shadows and decorative elements.

## 3. Typography

Use the existing font family consistently.

Section headings: 20-22 sp, bold
Product titles: 14-16 sp, semibold
Product prices: 18-20 sp, bold
Body text: 14 sp
Secondary text: 12-13 sp
Badges: 11-12 sp, semibold

Support accessibility text scaling.
Avoid unnecessary uppercase text and truncated headings.

## 4. Layout and Spacing

Use a consistent spacing scale:
4, 8, 12, 16, 20, 24, 32 dp.

Page horizontal padding: 16 dp
Section spacing: 24-28 dp
Product card spacing: 12 dp
Product card radius: 16 dp
Banner radius: 20 dp
Button radius: 12 dp

Use responsive constraints instead of rigid screen dimensions.

## 5. Product Cards

Maintain consistent:
- Product image container dimensions
- Image proportions
- Product title heights
- Condition badge placement
- Storage information
- Price alignment
- Discount badge placement
- Wishlist button placement
- Cart button placement

Preserve product image aspect ratios.
Use transparent images on colored category cards.
Never distort product images.

## 6. Homepage

Avoid unnecessary repetition of products and sections.

Recommended section structure:
- Header and sticky search
- Promotional banner
- Quality assurance
- Shop by Condition
- Shop by Category
- Deals of the Day
- Flash Sale, when active
- Shop by Budget
- Best Sellers
- Shop by Brand
- iCON Renewed
- New Arrivals
- Recently Viewed
- Recommended for You

Use real catalog and promotion data.
Do not invent discounts, stock or sales figures.

## 7. Product Conditions

Use consistent customer-facing labels:
- Brand New
- iCON Renewed
- Pre-Owned

Explain that iCON Renewed means certified refurbished
where necessary.

Use distinct and consistent condition badge colors.

## 8. Navigation

Provide intuitive mobile navigation.

Avoid unnecessary duplicate navigation and actions.
Use identifiable icons and meaningful labels.
Respect safe areas and system navigation insets.
Ensure floating navigation does not hide content.

## 9. Animations

Use subtle and purposeful animations.

Prefer short transitions around 150-300 milliseconds.
Support reduced motion.
Avoid distracting or infinite decorative animations.

## 10. Flutter Architecture

Preserve existing MVVM architecture.
Continue using Provider for state management.
Prefer Consumer and Selector for targeted rebuilds.
Keep business logic outside UI widgets.
Do not unnecessarily use setState for shared state.

Centralize:
- Colors
- Typography
- Spacing
- Border radii
- Theme settings

Extract reusable components into common widget folders.
Keep screen-specific widgets in their respective folders.

## 11. Performance

Use const widgets where possible.
Use lazy-loading lists, grids and slivers.
Cache network images appropriately.
Avoid unnecessary widget rebuilds.
Avoid expensive intrinsic layouts and nested scrolling.
Preserve smooth scrolling performance.
Do not introduce unnecessary packages.

## 12. Safety and Compatibility

Preserve all existing functionality.
Preserve Odoo API integrations.
Do not modify backend models or database schemas.
Do not remove features without explicit approval.
Do not change actual product or pricing data.
Do not redesign unrelated screens.

## 13. UX Quality

Support:
- Loading and skeleton states
- Empty states
- Error states
- Retry actions
- Accessible touch targets
- Android and iOS layouts
- Small and large phone screens
- Light and dark themes where already supported

## 14. Workflow

Before changing an existing screen:

1. Inspect the existing widgets and architecture.
2. Identify visual and usability issues.
3. Apply UI/UX Pro Max recommendations where suitable.
4. Apply Mobile Design recommendations.
5. Enforce the iCON design system.
6. Implement focused improvements.
7. Run flutter analyze and relevant tests.
8. Report changed files and remaining issues.
