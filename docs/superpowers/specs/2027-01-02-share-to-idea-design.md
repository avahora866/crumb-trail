# Share to a meal idea: design

## Intent
Sharing an Instagram or TikTok post sends only a link, which the paste screen
can't read ("No ingredients found"). The user wants a share to keep the link.

## Decided by the user
- Every share adds a meal idea, never a recipe.
- The link is filled in automatically; the user types the name.

## Approaches
1. **Save the link as a meal idea (picked).** Works for any site, stays offline.
2. Also fetch the caption. Needs internet access; unreliable for Instagram.
3. Read the video with an AI service. Paid, and a big change for an offline app.

## Design
- A share opens **New idea** with the first web address in the text as the
  link and an empty name. Nothing is stored until Save.
- Builder's call: other shared text goes in the notes, so a caption isn't lost.
- Pasting a recipe from Home or a recipe's menu is unchanged.

## Non-goals
Opening the link, reading the post, guessing the name.
