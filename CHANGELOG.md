# Version history

## 2.3.2 — December 2026
- **No more lost frames in Safari.** Safari's video encoder was in its "keep up at all costs" mode,
  which throws frames away when busy (5 went missing in a 16-slide 4K slideshow, making small skips).
  It now uses the same "don't skip anything" mode as Chrome and Edge, and if Safari holds on to
  frames, DeepParallax asks it to finish them. The report says if any frames were thrown away.
- **Faster exports in Safari.** Frames with nothing drawn over them (no words, fade or transition),
  which is most of them, now go to the video encoder straight from the pixels the 3D drawing
  produced, instead of being copied out of a canvas again. Frames with words or fades still take the
  safe route, so the flashing fixed in 1.9.3 doesn't come back. Also used by the Mac app.

## 2.3.1 — December 2026
- **Much faster morphs, especially in Safari.** The bending and dissolving of a morph is now done on
  the graphics chip, instead of drawing hundreds of small triangles on the main processor (which is
  how Safari draws ordinary pictures in DeepParallax). Morph-heavy slideshows in Safari were taking
  many times longer than in Edge.
- The export report (Browser check → Copy a report) now says where an export's time went: 3D
  drawing, morphs, handing frames to the video encoder, and waiting for it.

## 2.3.0 — December 2026
- **Automatic morph points follow the object's edge much more closely.** The object is now found by
  trying several depth levels and keeping the outline that runs along the sharpest steps in the
  depth map, so the whole object is outlined, not just its nearest part.
- **North, east, south, west first.** The top, right, bottom and left extremes of the object are
  placed first, then one point in each gap between them, on the spot that sticks out (or curves
  in) the most. Top always pairs with top, right with right, and so on.
- No more automatic point in the middle of the object: every automatic point is on the outline and
  on the dashed line in the point editor.

## 2.2.2 — December 2026
- **Export time estimate.** The export area and the Slides tab now show the video's length and about
  how long it will take to make. The first estimate is a rough guess; after each export the real
  speed of that device and browser is remembered, so estimates improve.
- In Safari on a Mac, a tip explains that **Chrome or Edge usually export faster**, especially at 4K.
- **The morph point editor fits phone screens:** the two pictures sit one above the other, the
  buttons wrap, and the dots stay large enough to drag with a finger. Wording now says "this slide"
  and "next slide" instead of left and right.

## 2.2.1 — December 2026
- **Choosing Morph as the Standard transition** now opens the point editor too (before, only a
  slide's own transition did). If your slides don't morph yet, a message explains that
  *Use it for every slide* applies it, and that button then opens the editor.
- **◀ Previous morph / Next morph ▶** in the point editor step through every morph in the show.

## 2.2.0 — December 2026
- **The morph point editor opens by itself** when you choose Morph, showing the two pictures side by
  side with their numbered points. It is larger, and fits on screen with its preview.
- **Easier to check:** a dashed line joins the points in order on both pictures, and pointing at a
  dot rings its partner on the other picture. The transition panel shows small copies of both
  pictures with their points; click them to open the editor.
- **Easier to fix:** *⟲ / ⟳ Turn right-hand numbers* moves all the right-hand numbers one place
  round the object; *⇄ Reverse right-hand order* makes them run the other way; *↶ Undo* (⌘Z).
- **Morph Lab-style adding:** click a spot on one picture, then the matching spot on the other.
- **▶ Play the morph** loops it at its real length, and the preview can show where each point
  travels (start, end and current position).
- Points you move keep their place in the outline, so the object stays cleanly outlined.

## 2.1.0 — December 2026
- **Morph Lab-style automatic morph points.** The morph finds the object with the depth map and places
  8 points (or 6) around it, one at its outermost spot in each direction, clockwise from the top. The
  same is done on the next picture, so 1 goes to 1, 2 to 2 and so on: top to top, right to right.
  (Before, 28 points were spread along the outline, which made the morph busy and jarring.)
- **Smoother morph.** Pictures are now bent like a rubber sheet pinned at the points (a thin-plate
  spline) instead of being stretched in large flat triangles, so there are no creases or folds.
- New settings for a morph: **Points around the object** (8 or 6) and **Also match the horizon**
  (off at first). *Background follows by* now starts at 0%, as in Morph Lab.

## 2.0.2 — December 2026
- **Fixed on iPad: "map async was not successful"** while creating a depth map. iPads and iPhones now
  create depth maps on the main processor (a little slower, but reliable). On any device, if the
  graphics chip fails part-way through, DeepParallax switches to the main processor and carries on,
  and remembers to use it next time. Choosing *Create depth maps on: Graphics chip* on the Depth tab
  still forces the graphics chip.

## 2.0.1 — November 2026
- **DeepParallax for Mac and iPad** (folder `swift-app`): a Swift app around DeepParallax. Apple's own
  encoder writes the videos (H.264 or HEVC up to 4K, soundtrack as AAC); files save straight to
  Downloads on a Mac, and to the app's folder and Share sheet on an iPad. The page works out by
  itself when it is inside the app; in a browser nothing changes.
- Fixed: starting a second export (or preview, or Play all) while one was running caused an error.
  It now asks you to wait.

## 1.9.6 — November 2026
- On-screen wording now talks about **creating the depth map** instead of "the AI": for example the
  **Create the depth map** button, **Depth map quality**, **Create depth maps on**, and the
  **depth map files** that are downloaded the first time.

## 1.9.5 — November 2026
- **Parallax on title cards.** Cards are built from layers at different depths (background, floating
  lights, words) that move apart as a gentle camera pushes in, pulls out, drifts, rises or orbits.
  Cards can also have a background picture (choose, paste or ⌘V), darkened for readable words.
- **Smoother Play all.** Opening a photo during playback used to send it to the graphics chip three
  times and process its depth map up to three times, which caused stutters mid-move. Photos are now
  opened in one pass, every slide is prepared before playback starts, processed depth maps are kept
  for re-use, and morph points are worked out in advance. A depth map that can't be made no longer
  stops Play all.
- **Moves** section on the Slides tab (in place of Random moves), like Transitions: a standard move
  with length and intensity for new photos, "Use it for every slide" and Random moves.
- Each slide's Length and Intensity now have sliders as well as number boxes.
- The Soundtrack section is now above the list of slides.
- The play button shows pause while playing.
- Removed the Cross-blur and Cross zoom transitions. Slides that used them now use Crossfade.

## 1.9.4 — November 2026
- **Fixed: flashes and jumps in videos made in Safari (again, at the root).** Safari kept the app's
  working pictures on the graphics chip and recycled that memory, and in long 4K exports it sometimes
  handed back an old picture, with some rows in the wrong colour order. In Safari those pictures now
  stay in ordinary memory.
- **Fixed: dragging slides to reorder them** stopped after the first step in Safari. The panel also
  scrolls when you drag near its top or bottom edge.
- **+ Title card** goes above the first slide when the first slide is selected, below the selected
  slide otherwise, and at the end when nothing is selected.

## 1.9.3 — November 2026
- **Fixed: flashing, torn and wrongly coloured frames in videos made in Safari.** Safari reads a
  canvas for video a moment after it is handed over, by which time the next frame had started
  drawing on it, so frames could be mixed (half one picture, half another, sometimes with red and
  blue swapped). In Safari every frame is now handed over as its own copy of the pixels.
- **Smoother cross-blur and cross zoom.** The blur now shrinks the picture in halving steps, which
  averages properly in every browser; Safari made the old single big step look blocky.

## 1.9.2 — November 2026
- **Fixed: no sound in videos made in Safari.** Safari's sound encoder describes its AAC sound in a
  way the MP4 file didn't expect, so players saw "0 channels" and stayed silent. DeepParallax now
  writes the sound description itself.
- **Fixed: slideshows flashing the depth view in Safari.** When a 3D canvas is drawn onto another
  canvas, Safari can hand back the picture from the step before, which was sometimes the depth view
  used to find morph points. Saved frames are now copied directly from the graphics chip's pixels.

## 1.9.1 — November 2026
- **Soundtrack.** Add a music file (MP3, M4A, WAV or AIFF), or drop one onto the preview or the
  side panel. Set the volume, where in the song to start, fade in, fade out, and whether to repeat a
  short song. The music goes into the slideshow video and the Main tab's video, and plays during
  Play all and Quick preview. It is saved as AAC sound inside the MP4.
- **Better automatic morph points.** The near shape's outline is now followed edge to edge, like
  placing points by hand in Morph Lab: 28 points, evenly spaced and numbered in order around both
  shapes, with the numbering turned so point 1 meets its closest match. (Before, points could pair
  with the wrong part of the outline, which folded the picture.) Shapes that fill most of the width
  are now found too, so those morphs are no longer plain dissolves.
- **▶ Preview titles** button on the Text tab plays the slide from the start to show the text
  coming in and going out.
- The finished video on the Slides tab now fits the panel instead of showing at full 4K size.
- Exports use much less memory: scratch pictures are released as soon as each transition ends.
  This is aimed at the flashes and lines seen in some 4K exports in Safari.
- A background tidy-up can no longer change the wrong photo while a slideshow is being drawn.

## 1.9.0 — November 2026
- **▶ Play all** plays the whole slideshow live in the preview, with transitions, titles and the
  fade in and out. Click the preview or press Esc to stop.
- **Automatic morph points.** The morph finds the nearest shape in both pictures (using the depth
  map) and places matching points around its outline, plus points along the horizon. Your own points
  are kept, and any automatic point you drag becomes yours.
- **Layered morph.** "Background follows by" lets the near layer move and dissolve first, with the
  background catching up a moment later.
- The Slides tab now starts with Play all, Transitions and Random moves, above the list of slides.
  The shuffle options are tucked into a "Shuffle options" section.

## 1.8.0 — November 2026
- **Slideshows.** The Batch tab is now the **Slides** tab. Export one slideshow video with
  transitions, or one video per slide.
- **Titles and lower thirds** on every photo (new **Text** tab), with typeface, size, colour, shadow
  and animation choices. Text is drawn sharply on top of the 3D picture.
- **Title cards:** plain cards with words, a colour, gradient or glow background, placed anywhere in
  the show.
- **Transitions**, set separately for each slide: cut, crossfade, fade through black, dip to colour,
  cross-blur, cross zoom, directional wipe, push, slide over, iris, star wipe, clock wipe, and
  **morph** with matching points (after Morph Lab). Random transitions and "use for every slide".
- **Quick preview** of the whole slideshow or of a single transition, at low resolution.
- **Fixed on iPad:** exports failed with "Canvas has no frame". Every frame is now built on an
  ordinary 2D canvas before it becomes video, with a pixel-copy backup. A tip suggests 1080p on
  iPhone and iPad, where 4K often runs out of memory.

## 1.7.2 — November 2026
- **Delete all** button above the batch list.
- Fixed: a deleted photo could reappear in the next batch, because it stayed open in the preview.
  Removing the photo on screen now shows the next one, or clears the preview if none are left.

## 1.7.1 — November 2026
- The repository now opens with a launcher page (`index.html`); the app is `DeepParallax.html`.
- Added an "About and licences" section on the Main tab.
- The Detailed AI model is now labelled "non-commercial use only".

## 1.7.0
- The AI now works in browsers that block downloads from other websites (Edge on iPhone and iPad
  opening a file from Files). The AI's control program is built in, and the two large AI files can
  be chosen by hand once, then kept on the device.

## 1.6.1
- iPhone and iPad: finished videos open a "ready" box with **Save to Photos / Share** instead of a
  download that iOS might block.
- Export batch with an empty batch now uses the open photo.
- Stopped iOS zooming in when a number box is tapped.

## 1.6.0
- In Whole photo framing, the photo's frame now stays fixed and square. Camera moves happen inside
  it and never tilt or move its edges.

## 1.5.1
- Clicking anywhere on a batch row shows that photo.
- One video per photo can be saved as a single ZIP file (one download).

## 1.5.0
- **Batches:** many photos, each with its own move, length, intensity, crop and depth map.
  Shuffle moves at random. Export separate videos or one joined video.
- **Reset all Look settings** button.
- Fixed exports stalling in Safari (the video encoder was being waited on too strictly).
- AI fallback for iPhone and iPad (older-style ONNX Runtime).
- WebGPU self-test before use, and a "Copy a report" button in Browser check.

## 1.4.0
- WebGPU drawing for browsers that have WebGL switched off.

## 1.3.0 – 1.3.1
- Crop edges, "keep the photo's outer edges straight", four turning push/pull moves.
- Backup mode: smoother picture, no more stuck exports.

## 1.2.0
- Backup renderer that needs no graphics chip.

## 1.1.0 – 1.1.2
- Main tab with all the essentials; moves as icon buttons.
- Whole photo framing, drag and pinch to reposition.
- On-screen error messages and Browser check.

## 1.0.0
- First version: AI depth map, parallax camera moves, keyframes, depth of field, look, MP4 export up
  to 4K.
