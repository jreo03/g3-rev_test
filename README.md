# g3-rev_test
Experimental Vehicle Granular Synthesis for Godot 3

project published from [this video](https://youtu.be/VPgYfvAt4GI)

this is a vehicle engine synthesizer for godot 3. it does not use a spectrogram analysis approach. instead, it finds a similar window ahead of the audio. 
this project is currently not at its reliable state and almost impossible to get along. everything is messy and i've not used AI to write them let alone do clean-ups. additionally they barely have comments explaining things.

# execution instructions:
> - you need selected_keyframe at -1, bake_adapt_pitch and baked_running disabled, and speed at 1.0
1. find an accelerating engine sound (or decelerating sound and reverse it)
2. convert the sound to wav using unsigned 8-bit codec
3. drag the file onto the sample property
4. you will have to manually calibrate the loop finder:
> - keep on listening, starting typically at the very middle of the sound. use look_sample to get the position of the sound, use look_direction_until_unexpected_length to automatically sweep through the sound and stop once it detects an unexpected length.
> - lookup_limit is the amount of snapshots cached. too high might result in longer clip and vise versa and would potentially be inaccurate or sound off
> - lookup_size is the size for all snapshots
> - lookup_offset  adds an offset to the snapshot collector from the beginning
> - there are properties called append_lookupsize_to_curve and append_lookupoffset_to_curve. they're basically just buttons to apply the respective values at a specific position of the sound, making them change as the system renders.
> - if you need to preview the respective values at a certain position of the sound, click set_lookup_values_to_curve

5. once you're done with all the predicament, enable render_keyframes, and then render_up when you're ready. start at the lowest possible look_sample value on zero cross
6. disable render_up once it reaches the end of the sound.
7. you will have to manually fix up some mess made from the rendering process:
> - use selected_keyframes to listen to each keyframe
>  the renderer (if render_up left enabled) still appends keyframes at the end of the sound, so use selected_keyframes to find any duplicates at the near top and erase them, or simply reduce the size of keyframes
> - if a keyframe appears incorrect in length, find a keyframe before it that seems intact and click is_start and do the same for is_end at the other direction. then click fix_by_guess_keyframe_length and click correct_keyframe to apply
> - to manually adjust the length of a keyframe, click EDITOR_refresh_props or un-select and re-select the player node to refresh properties, then adjust clip_start and clip_end to your liking and click correct_keyframe to apply
> - to adjust the phase of a keyframe (adjusting both start and end at the same time, use move_keyframe. click correct_keyframe to apply.
> - to adjust the phase of a load of keyframes, first, set stable_keyframe_end to what seems like a stable keyframe (typically what keyframe you've selected) and set stable_keyframe_start to the most severely moved keyframe (typically lower), then adjust translate_by to your liking then click translate_keyframes.
8. after that next set of issues, click bake_keyframes, then baked_rev_ids_into_array.
9. enable bake_adapt_pitch and baked_running to enable runtime. use bake_revtest to sweep across the rev range

# additional:
- baked_reverse plays each grain backwards. you would want to enable it when using a reversed deceleration sample for authenticity.
- baked_runtime_method on 3 is contrary to what my video showed. it saves samples instead of playing the same audio source at a keyframe. you need to click render (not to be confused with render_up) which save the samples of the audio into chunks regarding keyframes into rendered_samples, then click render_linear_filter_all, and then click render_get_pitch for the proper revs.
- silvia.tscn is sampled off [this video](https://youtu.be/P1CN4it9EaY)
- wav reader is based on [a forum post by Zylann](https://forum.godotengine.org/t/how-to-read-audio-samples-as-1-1-floats/19957/2)


## WARNING: sometimes the properties have no reset button for whatever reason, so be sure to copy keyframes, reload scene (or the project entirely) and then paste the keyframes.
