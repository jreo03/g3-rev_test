tool
extends AudioStreamPlayer

export var DB_draw_waveforms: bool
export var sample: AudioStreamSample setget set_sample
export var sample_arr: PoolRealArray
func set_sample(val):
	sample = val
	var newarr = read_samples(sample)
	sample_arr = newarr
	property_list_changed_notify()
	draw_clip()

export var smoothen_sample: bool setget xsmoothen_sample
export var smoothing: float = 0.1
func xsmoothen_sample(val: bool):
	if !val:
		return
	var old_arr: Array = sample_arr
	sample_arr.clear()
	
	var new_arr: PoolRealArray
	
	var c_pos: float
	
	for i in old_arr:
		
		var dist: float = c_pos - i
		
		c_pos -= dist/max(abs(dist)*smoothing, 1.0)
		
		new_arr.append(c_pos)
		
	sample_arr = new_arr
	draw_clip()
	property_list_changed_notify()

var playback: AudioStreamPlayback = get_stream_playback()
export var sample_hz: int = 44100 # Keep the number of samples to mix low, GDScript is not super fast.

export var lookup_offset: int setget xlookup_offset

func xlookup_offset(val):
	lookup_offset = val
	findloop(look_sample)

export var lookup_size: int = 240 setget xlookup_size
func xlookup_size(val: int) -> void:
	lookup_size = val
	findloop(look_sample)

export var look_direction_until_unexpected_length: int
export var look_direction_use_lookup_curves: bool
export var look_direction_length_difference_window: int

export var append_lookupsize_to_curve: bool setget xappend_lookupsize_to_curve
func xappend_lookupsize_to_curve(val: bool) -> void:
	if !val:
		return
	lookup_size_regions.add_point(Vector2(float(look_sample)/float(sample_arr.size() -1), lookup_size), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	property_list_changed_notify()
export var append_lookupoffset_to_curve: bool setget xappend_lookupoffset_to_curve
func xappend_lookupoffset_to_curve(val: bool) -> void:
	if !val:
		return
	lookup_offset_regions.add_point(Vector2(float(look_sample)/float(sample_arr.size() -1), lookup_offset), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	property_list_changed_notify()
	
export var lookup_limit: int = 100
export var look_sample: int = 100724 setget findloop
func findloop(val):
	if not selected_keyframe == -1:
		return
	$reference.clear_points()
	next_similar_waves.clear()
	previous_similar_waves.clear()
	var from: int = val
	var to: int = val + lookup_size
	
	
	
	if DB_draw_waveforms:
		for i in range(lookup_size):
			var _wave: float = sample_arr[from + i]
			previous_similar_waves.append(_wave)
			$reference.add_point(Vector2(i,_wave*240),i)
	else:
		for i in range(lookup_size):
			var _wave: float = sample_arr[from + i]
			previous_similar_waves.append(_wave)
	
	var leaderboard: Dictionary
	var leaderboard_ids: Array
	var stepped: int
	
	to += lookup_offset
	
	while true:
		var _buffer: Array
		var _score: float
		
		for i in range(lookup_size):
			var _wave: float = sample_arr[to + i]
			var _dist: float = _wave - previous_similar_waves[i]
			_buffer.append(_wave)
			_score += abs(_dist)
		
		leaderboard[_score] = _buffer
		leaderboard_ids.append(to)
		to += 1
		stepped += 1
		if to>sample_arr.size() or stepped>lookup_limit:
#			printerr("lookup timeout")
			break
	
	var lowest: float = 99999
	var end_position: int
	var l_id: int
	for i in leaderboard:
		if lowest>i:
			lowest = i
			end_position = leaderboard_ids[l_id]
		l_id += 1
	
	next_similar_waves = leaderboard[lowest]
	
	look_sample = val
	
	clip_start = val
	move_keyframe = val
	clip_end = end_position
	
	$end.clear_points()
	$start.clear_points()
	$stitched.clear_points()
	
	previous_similar_pos = val
	next_similar_pos = end_position
	calibrate_clip_length = end_position - val
	
	# ok
	
#	lookup_limit = calibrate_clip_length
#	lookup_offset = calibrate_clip_length - calibrate_clip_offset
	
	# ok end
	
	if DB_draw_waveforms:
		var skipprv: bool
		for i in range(previous_similar_waves.size()):
			if skipprv:
				skipprv = false
			else:
				skipprv = true
				var _wave: float = previous_similar_waves[i]
				$start.add_point(Vector2(i,_wave*240),i)
		skipprv = false
		for i in range(next_similar_waves.size()):
			if skipprv:
				skipprv = false
			else:
				skipprv = true
				var _wave: float = next_similar_waves[i]
				$end.add_point(Vector2(i,_wave*240),i)
	
	
		var created: int
		
		
		var st_distance: int = end_position - val
		var skip: bool
		print(st_distance)
		$stitched.clear_points()
		for i in range(st_distance):
			if skip:
				skip = false
			else:
				skip = true
				var _wave: float = sample_arr[from + i]
				previous_similar_waves.append(_wave)
				$stitched.add_point(Vector2(i,_wave*240),i)

#	print([val,end_position])

var iterated_float: float

var next_similar_waves: Array
var previous_similar_waves: Array

var next_similar_pos: int
var previous_similar_pos: int
export var calibrate_clip_length: int
export var calibrate_clip_offset: int

export var latency_reduction: int = 2500
export var speed: float = 1

var bufferclip_start: int
var bufferclip_end: int
export var use_buffer_clip: bool

export var clip_start: int setget xclip_start
func xclip_start(val):
	clip_start = val
	move_keyframe = val
	draw_clip()
	
export var clip_end: int setget xclip_end
func xclip_end(val):
	clip_end = val
	draw_clip()
export var clip_find_zero_crossings: bool setget xclip_find_zero_crossings
func xclip_find_zero_crossings(val):
	if !val:
		return
	
	var current_start_sample: float = sample_arr[clip_start]
	var current_end_sample: float = sample_arr[clip_end]
	
	var start_is_up: bool = current_start_sample>0
	var end_is_up: bool = current_end_sample>0
	
	while true:
		if sample_arr[clip_start]<0 and start_is_up or sample_arr[clip_start]>0 and !start_is_up:
			break
		clip_start += 1
		clip_end += 1

	draw_clip()
export var sine_window_size: int setget xsine_window_size
func xsine_window_size(val: int):
	sine_window_size = val
	$window.clear_points()
	for i in range(val):
		var _wave: float = sample_arr[clip_start + i]
		$window.add_point(Vector2(i, _wave*240),i)


export var lookup_size_regions: Curve
export var lookup_offset_regions: Curve

export var render_up: bool
export var render_keyframes: bool

export var find_similar_next: bool setget xfind_similar_next
export var set_lookup_values_to_curve: bool setget xset_lookup_values_to_curve
func xset_lookup_values_to_curve(val, refresh: bool = true):
	lookup_size = lookup_size_regions.interpolate_baked(float(look_sample)/float(sample_arr.size()))
	lookup_offset = lookup_offset_regions.interpolate_baked(float(look_sample)/float(sample_arr.size()))
	if refresh:
		findloop(look_sample)
		property_list_changed_notify()

func xfind_similar_next(val):
	if !val:
		return
	xset_lookup_values_to_curve(true, false)
	findloop(next_similar_pos)

export var keyframes: Array
export var selected_keyframe: int = -1 setget xselected_keyframe
export var compare_next: bool
export var compare_next_delay: int
var rt_compare_next_delay: int
export var correct_keyframe: bool setget xcorrect_keyframe
func xcorrect_keyframe(val):
	if !val:
		return
	keyframes[selected_keyframe][0] = clip_start
	keyframes[selected_keyframe][1] = clip_end

export var is_start: bool setget xis_start
func xis_start(val: bool):
	if !val:
		return
	stable_keyframe_start = selected_keyframe
	property_list_changed_notify()
export var is_end: bool setget xis_end
func xis_end(val: bool):
	if !val:
		return
	stable_keyframe_end = selected_keyframe
	property_list_changed_notify()

export var delete_keyframes_before: bool setget xdelete_keyframes_before
func xdelete_keyframes_before(val: bool):
	if !val:
		return
	for i in range(selected_keyframe):
		keyframes.remove(0)
	property_list_changed_notify()
	
export var draw_clip_on_keyframe_switch: bool
export var stretch_clip_to_size: float
export var refresh_props_on_keyframe_switch: bool
var past_revtest_keyframe: int
func xselected_keyframe(val):
	selected_keyframe = clamp(val, -1, keyframes.size() -1)
	clip_start = keyframes[selected_keyframe][0]
	move_keyframe = clip_start
	clip_end = keyframes[selected_keyframe][1]
	if draw_clip_on_keyframe_switch:
		draw_clip()
	if refresh_props_on_keyframe_switch:
		property_list_changed_notify()
export var move_keyframe: int setget xmove_keyframe
func xmove_keyframe(val: int):
	move_keyframe = val
	var plength: int = clip_end - clip_start
	clip_start = val
	move_keyframe = clip_start
	clip_end = val + plength
	draw_clip(clip_start, clip_end, false)

export var translate_keyframes: bool setget xtranslate_keyframes
func xtranslate_keyframes(val: bool):
	if !val:
		return
	var it: int = stable_keyframe_end - stable_keyframe_start
	
	for i in range(it):
		var progress: float = float(i)/float(it-1)
		
		xmove_keyframe(move_keyframe +translate_by*progress)
		xcorrect_keyframe(true)
		xselected_keyframe(selected_keyframe - 1)

	property_list_changed_notify()

export var translate_by: int setget xtranslate_by
func xtranslate_by(val: int):
	xmove_keyframe(move_keyframe + (val - translate_by))
	translate_by = val

export var move_keyframe_by_next_similarity: bool setget xmove_keyframe_by_next_similarity
export var lookup_iterations: int = 8
export var loop_move_keyframe_by_next_similarity: bool setget xloop_move_keyframe_by_next_similarity
export var loop_until: int
func xloop_move_keyframe_by_next_similarity(val: bool):
	if !val:
		return
	while true:
		if selected_keyframe == 0:
			break
		if loop_until>0 and selected_keyframe == loop_until:
			break
		xmove_keyframe_by_next_similarity(true)
		xcorrect_keyframe(true)
		xselected_keyframe(selected_keyframe - 1)
	
	property_list_changed_notify()
	
func xmove_keyframe_by_next_similarity(val: bool):
	if !val:
		return
	
	var next_keyframe = keyframes[selected_keyframe + 1]
	var next_keyframe_sample: Array
	
	for i in range(next_keyframe[1] - next_keyframe[0]):
		next_keyframe_sample.append(sample_arr[next_keyframe[0] + i])
	
	var snapshots: Array
	var starting_point: int = keyframes[selected_keyframe][0]
	
	for cycle in range(lookup_iterations):
		var newarr: Array
		for i in range(next_keyframe_sample.size()):
			newarr.append(sample_arr[starting_point + i])
		snapshots.append([starting_point, newarr])
		starting_point -= 1
		
	var scored: Dictionary
	
	for i in snapshots:
		var dq: float
		var counted: int
		for o in next_keyframe_sample:
			dq += abs(o - i[1][counted])
			counted += 1
		scored[dq] = i
			
	var lowest: float = INF
	for i in scored:
		lowest = min(lowest, i)
	
	var result = scored[lowest]
	xmove_keyframe(result[0])
	property_list_changed_notify()

	
export var keyframe_align_to_zero: bool setget xkeyframe_align_to_zero
func xkeyframe_align_to_zero(val):
	if !val:
		return
	
	var start_is_up: bool = sample_arr[clip_start]>0
	var end_is_up: bool = sample_arr[clip_end]>0
	
	while true:
		if !start_is_up and sample_arr[clip_start]>0 or start_is_up and !sample_arr[clip_start]>0:
			break
		clip_start += 1
		clip_end += 1
	
	draw_clip()
	property_list_changed_notify()

export var stable_keyframe_start: int
export var stable_keyframe_end: int
export var fix_by_guess_keyframe_length: bool setget xfix_by_guess_keyframe_length
func xfix_by_guess_keyframe_length(val: bool):
	if !val:
		return
	var startend_length: float = float(stable_keyframe_end) - float(stable_keyframe_start)
	var progressed: float = float(selected_keyframe - stable_keyframe_start)/startend_length
	
	var start_keyframe_length: float = keyframes[stable_keyframe_start][1] - keyframes[stable_keyframe_start][0]
	var end_keyframe_length: float = keyframes[stable_keyframe_end][1] - keyframes[stable_keyframe_end][0]
	
	var lerped_length: float = lerp(start_keyframe_length, end_keyframe_length, progressed)
	
	clip_end = clip_start + lerped_length
	draw_clip(clip_start, clip_end)
	property_list_changed_notify()

export var align_all_keyframes_to_zero: bool setget xalign_all_keyframes_to_zero
func xalign_all_keyframes_to_zero(val):
	if !val:
		return
	while true:
		xkeyframe_align_to_zero(true)
		xcorrect_keyframe(true)
		xselected_keyframe(selected_keyframe +1)
		if selected_keyframe == keyframes.size()-1:
			break

export var keyframe_move_direction: int
export var keyframe_move_delay: int
export var keyframe_adapt_pitch: bool
export var keyframe_target_pitch: float = 1.0

export var baked_rev_ids: Curve
export var bake_keyframes: bool setget xbake_keyframes
func xbake_keyframes(val):
	if !val:
		return
	baked_rev_ids = Curve.new()
	baked_rev_ids.max_value = keyframes.size()-1
	
	var shortest: int = (keyframes[keyframes.size()-1][1] - keyframes[keyframes.size()-1][0])
	
	var highest: int = -1
	
	for i in range(keyframes.size()):
		var pitch: float = float(i)/float(keyframes.size()-1)
		var found_length: float
		var found_id: int
		var dist: float = 999999999.0
		if pitch>0:
			var expectation: float = float(shortest)/pitch
			for o in range(keyframes.size()):
				var leg: float = keyframes[o][1] - keyframes[o][0]
				var dist2: float = abs(leg - expectation)
				if dist>dist2:
					dist = dist2
					found_length = leg
					found_id = o
				
			print("expecting %f, found %f, id is %d" % [expectation, found_length, found_id])
		if found_id>highest:
			highest = found_id
			baked_rev_ids.add_point(Vector2(pitch, found_id), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
		else:
			printerr("index went down")
	
	property_list_changed_notify()
export var baked_rev_ids_into_array: bool setget xbaked_rev_ids_into_array
func xbaked_rev_ids_into_array(val):
	if !val:
		return
	
	var newarr: Array
	
	for i in range(keyframes.size()):
		var progress: float = i/float(keyframes.size() -1)
		newarr.append(int(baked_rev_ids.interpolate(progress)))
	
	arrayed_rev_ids = newarr
	property_list_changed_notify()
	
export var arrayed_rev_ids: Array

export var bake_revtest: float setget xbake_revtest
export var bake_revtest_interpolation_weight: float = 10.0
func xbake_revtest(val):
#	xselected_keyframe(int(baked_rev_ids.interpolate_baked(val)))
	bake_revtest = val
#	$stitched.clear_points()
	
#	var skip: bool
#	var from: int = clip_start
#	for i in range(keyframes[selected_keyframe][1] - keyframes[selected_keyframe][0]):
#		if skip:
#			skip = false
#		else:
#			skip = true
#			var _wave: float = sample_arr[from + i]
#			previous_similar_waves.append(_wave)
#			$stitched.add_point(Vector2(i,_wave*240),i)
var bake_revtest_interp: float

export var bake_adapt_pitch: bool
export var bake_adapt_pitch_external: bool
export var baked_running: bool
export(int, 0, 3) var baked_runtime_method: int
export var baked_reverse: bool
export var baked_chop_prevention: float = 100.0
export var live_smoothening: float
var wave_offset: float

export var render_index_offset: float
export var render_lowest_rev: float
export var render_sweep_noise: float
var render_sweep: float
export var render_sweep_speed: float
var render_sweep_declared_limits: float
export var render_bufferside_interpolation: bool
export var render_sweep_depth: float
export(int, "always", "beyond endpoints only") var render_sweep_mode: int
var render_sweep_inv: bool

export var render: bool setget xrender
export var render_reverse_order: bool
export var rendered_samples: Dictionary
var sample_grain: Array
var sample_size: int

func xrender(val: bool):
	if !val:
		return
	print("rendered")
	var final_length: float = keyframes[keyframes.size() -1][1] - keyframes[keyframes.size() -1][0]
	
	var unsorted: Dictionary
	var new: Dictionary
	var new_reverse: Dictionary
	
	for i in keyframes:
		var c_length: float = i[1] - i[0] +1
		var position: float = final_length/c_length
		var wav: Array
		
		for o in range(i[1] - i[0]):
			wav.append(sample_arr[o + i[0]])
	
		unsorted[position] = wav
	
	var added: Array
	
	for i in range(unsorted.size()):
		var lowest: float = INF
		var existent: Array
		for o in unsorted:
			if lowest>o and not o in existent and not o in added:
				lowest = o
				existent.append(o)
		
		new[lowest] = unsorted[lowest]
		added.append(lowest)
	
	if render_reverse_order:
		for i in range(new.size()):
			var i_reverse: int = new.size() - 1 - i
			var slot = new[new.keys()[i_reverse]]
			
			new_reverse[new.keys()[i_reverse]] = slot
			print(i_reverse)
		
		rendered_samples = new_reverse
	else:
		rendered_samples = new
	property_list_changed_notify()

export var render_preview: int = -1 setget xrender_preview
func xrender_preview(val: int):
	render_preview = clamp(val, -1, rendered_samples.size() -1)
	
	if render_preview>=0:
		$rendered_preview.clear_points()
		var skip: int
		var drawn: int
		var slot = rendered_samples[rendered_samples.keys()[render_preview]]
		for i in slot:
			if skip == 0:
				$rendered_preview.add_point(Vector2(drawn, i*240))

			skip += 1
			if skip>2:
				skip = 0
			drawn += 1
		
		if stretch_clip_to_size>0:
			$rendered_preview.scale.x = stretch_clip_to_size/float($rendered_preview.points.size())
	

export var render_zero_all: bool setget xrender_zero_all
func xrender_zero_all(val: bool):
	if !val:
		return

	for i in rendered_samples:
		var slot = rendered_samples[i]
		var start_pos: float = slot[0]
		var end_pos: float = slot[slot.size() -1]
		
		var iterated: float
		var new_slot: Array
		for o in slot:
			var interp: float = iterated/float(slot.size()-1)
			var to_align: float = lerp(start_pos, end_pos, interp)
			new_slot.append(o - to_align)
			iterated += 1.0
		rendered_samples[i] = new_slot

export var render_normalize_all: bool setget xrender_normalize_all
func xrender_normalize_all(val: bool):
	if !val:
		return

	for i in rendered_samples:
		var slot = rendered_samples[i]
		
		var iterated: float
		var new_slot: Array

		var maximum: float
		for o in slot:
			var interp: float = iterated/float(slot.size()-1)
			maximum = max(maximum, abs(o))


		for o in slot:
			var interp: float = iterated/float(slot.size()-1)
			new_slot.append(o/maximum)
			
			
		rendered_samples[i] = new_slot
export var render_linear_filter_all: bool setget xrender_linear_filter_all
func xrender_linear_filter_all(val: bool):
	if !val:
		return
		
	var first_slot: float = INF
	for i in rendered_samples:
		first_slot = min(first_slot, i)
	
	var first_slot_length: int = rendered_samples[first_slot].size()
	
	for i in rendered_samples:
		var oldarr: Array = rendered_samples[i]
		var newarr: Array
		for o in range(first_slot_length):
			var iterated: float = float(o)*(float(first_slot_length)/float(first_slot_length))
			var iterated2: float = float(o)*(float(oldarr.size())/float(first_slot_length))
			
			var progress: float = iterated2 -int(iterated2)
			
			var blended: float = lerp(oldarr[int(iterated2)], oldarr[min(int(iterated2) +1, oldarr.size() -1)], progress)
			
			newarr.append(blended)
			
			
		rendered_samples[i] = newarr


export var EDITOR_refresh_props: bool setget xEDITOR_refresh_props
func xEDITOR_refresh_props(val):
	if !val:
		return
	
	draw_clip()
			
		
	property_list_changed_notify()

var allowed_start: int
var allowed_end: int

func get_relative_length_of_keyframe(idx: int) -> int:
	return (keyframes[idx][1] - keyframes[idx][0])/(keyframes[keyframes.size()-1][1] - keyframes[keyframes.size()-1][0])

func draw_clip(strt: int = clip_start, end: int = clip_end, onion: bool = true):
	if onion:
		$onion.points = $stitched.points
		if stretch_clip_to_size>0:
			$onion.scale.x = stretch_clip_to_size/float($onion.points.size())
	
	var skip: int
	var from: int = strt
	$stitched.clear_points()
	for i in range(end - strt):
		if skip == 0 or i == (end - strt)-1:
			var _wave: float = sample_arr[from + i]
			previous_similar_waves.append(_wave)
			$stitched.add_point(Vector2(i,_wave*240),i)
		skip += 1
		if skip>2:
			skip = 0
	
	if stretch_clip_to_size>0:
		$stitched.scale.x = stretch_clip_to_size/float($stitched.points.size())

var current_id: int
var next_id: int
var progress: float
var allowed_start2: int
var allowed_end2: int
var length_mod: float

var chop_preventor_idpos: float

var last_buffer: float

var print_skip: int

var delayed: int

var oscilloscope: Array
var osc_skip: int

var steered_point: float
var steered_point2: float

var selected_slot: Array
var scanner_pos: float

export var render_pitch_influence: float
export var render_get_pitch: bool setget xrender_get_pitch
export var render_interpolation_speed: float = 0.1
export var render_interpolation_weight: float
export var render_interpolation_weight_auto: float
export var render_live_normalization: bool
export var render_fake_noise: float = 0.1
export var render_fake_noise_sample: float = 0.1
export var render_added_bass: float = 0.0
export var render_cylinder_count: float = 1.0
export var render_chop_alignment: float = 0.01
var render_normalization: float = 1.0


func xrender_get_pitch(val: bool):
	if !val:
		return
	
	var highest: float = -INF
	var lowest: float = INF
	
	for i in rendered_samples:
		if i>highest:
			highest = i
		if i<lowest:
			lowest = i
	
	render_pitch_influence = 1.0/lowest
	property_list_changed_notify()

var buffer_offset: float

func fill_buffer_array(pb: AudioStreamPlayback):
	var avfr: int = pb.get_frames_available()
	var to_fill: int = avfr
	var stream_length: float = float(sample_size)
	var stream_limit: float = float(sample_size -1)
	var stream_limit_int: int = sample_size -1
	while to_fill > latency_reduction:
		bake_revtest_interp = lerp(bake_revtest_interp, bake_revtest, bake_revtest_interpolation_weight/float(latency_reduction))
		if bake_adapt_pitch:
			speed = bake_revtest_interp*render_pitch_influence
		elif bake_adapt_pitch_external and to_fill == latency_reduction +1:
			pitch_scale = bake_revtest_interp*render_pitch_influence
		scanner_pos += speed
		if scanner_pos>stream_limit:
			var cg: float = sample_grain[stream_limit_int]
			if render_bufferside_interpolation:
				interpolate_grain(60.0/float(to_fill))
			buffer_offset += cg - sample_grain[0]
			scanner_pos -= stream_limit
		
		var prog: float = scanner_pos -int(scanner_pos)
		var target: float = lerp(sample_grain[int(scanner_pos)], sample_grain[int(scanner_pos)+1], prog )
		
#		var target: float = sample_grain[int(scanner_pos)]
		var tdist: float = steered_point - target
		
		steered_point -= tdist/max(abs(tdist)*live_smoothening, 1.0)
		
		var buffer: float = steered_point
		pb.push_frame(Vector2.ONE*(buffer + (rand_range(-1.0, 1.0)*render_fake_noise) + buffer_offset))
		to_fill -= 1
		
		buffer_offset -= buffer_offset*render_chop_alignment

func interpolate_grain(delta: float):
	if render_sweep_mode == 0 or render_sweep_mode == 1 and (bake_revtest_interp<=render_lowest_rev or bake_revtest_interp>=1):
		if render_sweep_inv:
			render_sweep += delta*render_sweep_speed
			if render_sweep>=1:
				render_sweep = 1
				render_sweep_inv = false
		else:
			render_sweep -= delta*render_sweep_speed
			if render_sweep<=-1:
				render_sweep = -1
				render_sweep_inv = true
		var rsdwdist: float = (render_sweep_declared_limits - render_sweep_depth)
		render_sweep_declared_limits -= rsdwdist/max(abs(rsdwdist)/delta*render_sweep_speed, 1.0)
	else:
		render_sweep -= render_sweep/max(abs(render_sweep)/delta*render_sweep_speed, 1.0)
		render_sweep_declared_limits -= render_sweep_declared_limits/max(abs(render_sweep_declared_limits)/delta*render_sweep_speed, 1.0)
	var interp_offsetted: float = clamp(bake_revtest_interp, render_lowest_rev +render_sweep_declared_limits +render_sweep_noise, 1.0 -render_sweep_declared_limits -render_sweep_noise) + render_sweep*render_sweep_declared_limits + render_index_offset +rand_range(-1.0, 1.0)*render_sweep_noise
			
			
	var target_slot: Array
	var next_slot: Array
	var rendered_samples_id: Array = rendered_samples.keys()
	var target_position: float = rendered_samples_id[0]
	var next_position: float = rendered_samples_id[1]

	if interp_offsetted>rendered_samples_id[rendered_samples_id.size() -2]:
		target_position = rendered_samples_id[rendered_samples_id.size() -2]
	elif interp_offsetted>target_position:
		for i in rendered_samples:
			if interp_offsetted>i:
				target_position = i
			
	next_position = rendered_samples_id[rendered_samples_id.find(target_position) +1]
	
	target_slot = rendered_samples[target_position]
	next_slot = rendered_samples[next_position]
	var interp: float = clamp((interp_offsetted - target_position)/(next_position - target_position), 0.0, 1.0)
	var first_sample: Array = rendered_samples[rendered_samples.keys()[rendered_samples.size()-1]]
	var first_sample_size: int = first_sample.size()

	var osc_skip: int
	var cwa: float = clamp(render_interpolation_weight_auto*abs(interp_offsetted - bake_revtest), 0.0, 1.0)
	var wac: float = clamp(render_interpolation_weight, 0.0, 1.0)
	render_normalization = 0.0
	for i in range(first_sample_size):
		var iterated: float = float(i)
		var progress: float = float(i)/float(first_sample_size -1)
		
		var interp_random: float = clamp(interp +rand_range(-1.0, 1.0)*render_fake_noise_sample, 0.0, 1.0)
		
		var target_volume: float = lerp(target_slot[int(iterated)], next_slot[int(iterated)], interp_random)
		
		target_volume += lerp(cos(progress*PI*render_cylinder_count)/2.0, cos(progress*PI*(render_cylinder_count/4.0)), progress)*render_added_bass
#		target_volume += lerp(cos(progress*PI*render_cylinder_count), cos(progress*PI*(render_cylinder_count/2.0)), 0.0)*render_added_bass
		
		var dist: float
		if render_interpolation_speed>0:
			dist = target_volume - sample_grain[i]
			sample_grain[i] += dist/max(abs(dist)/render_interpolation_speed, 1.0)
		
		dist = target_volume - sample_grain[i]
		sample_grain[i] += dist*wac
		
		dist = target_volume - sample_grain[i]
		sample_grain[i] += dist*cwa
		
		render_normalization = max(abs(sample_grain[i]), render_normalization)
	
		if osc_skip<=0:
			osc_skip = 1
			oscilloscope.append(sample_grain[i])
			if oscilloscope.size()>512:
				oscilloscope.remove(0)
		else:
			osc_skip -= 1

func _fill_buffer(pb: AudioStreamPlayback, delta: float):
	var to_fill: int = pb.get_frames_available()
	var clipping: bool
	
	var kf_size: float = float(keyframes.size())
	var max_id: int = keyframes.size() -1
	var max_idf: float = float(keyframes.size() -1) 
	
	if clip_end>0 or clip_start>0:
		clipping = true

	if baked_running:
		if baked_runtime_method == 0:
			while to_fill > latency_reduction:
				print_skip += 1
				if print_skip>=100:
					print_skip = 0
				bake_revtest_interp = lerp(bake_revtest_interp, bake_revtest, bake_revtest_interpolation_weight/float(latency_reduction))
				
				if bake_adapt_pitch:
					speed = bake_revtest_interp*float(max(allowed_end, 128) - allowed_start)/float(keyframes[max_id][1] - keyframes[max_id][0])
				var iterated_float_next: float
				var buffer: float
				if baked_reverse:
					iterated_float -= speed
					if iterated_float<=allowed_start:
						current_id = arrayed_rev_ids[int(min(bake_revtest_interp*kf_size, max_idf))]
						
						var past_sample: float = sample_arr[int(iterated_float)]

						allowed_start = keyframes[current_id][0]
						allowed_end = keyframes[current_id][1]
						
						iterated_float = keyframes[current_id][1]
						buffer = sample_arr[int(iterated_float)] + wave_offset
						wave_offset += last_buffer - buffer
				else:
					iterated_float += speed
					if iterated_float>=allowed_end:
						current_id = arrayed_rev_ids[int(min(bake_revtest_interp*kf_size, max_idf))]
						
						var past_sample: float = sample_arr[int(iterated_float)]

						allowed_start = keyframes[current_id][0]
						allowed_end = keyframes[current_id][1]
						
						iterated_float = keyframes[current_id][0]

						buffer = sample_arr[int(iterated_float)] + wave_offset
						wave_offset += last_buffer - buffer

				buffer = sample_arr[int(iterated_float)] + wave_offset
				wave_offset = lerp(wave_offset, 0, 1.0/max(baked_chop_prevention, 1.0))

				pb.push_frame(Vector2.ONE*buffer)
				last_buffer = buffer
	#			pb.push_frame(Vector2.ONE*sample_arr[int(iterated_float)])
				to_fill -= 1
		elif baked_runtime_method == 1:
			while to_fill > latency_reduction:
				print_skip += 1
				if print_skip>=100:
					print_skip = 0
				bake_revtest_interp = lerp(bake_revtest_interp, bake_revtest, bake_revtest_interpolation_weight/float(latency_reduction))

				if bake_adapt_pitch:
					speed = bake_revtest_interp*float(max(allowed_end, 128) - allowed_start)/float(keyframes[max_id][1] - keyframes[max_id][0])
				var iterated_float_next: float
				var buffer: float
				if baked_reverse:
					iterated_float -= speed
					if iterated_float<=allowed_start:
						var lookthrough: float = min(bake_revtest_interp*kf_size, max_idf)
						var int_lookthrough: int = int(lookthrough)
						var int_lookthrough_advanced: int = min(int(lookthrough) +1, max_id)
						
						var current_id_float: float = lerp(
							arrayed_rev_ids[int_lookthrough],
							arrayed_rev_ids[int_lookthrough_advanced],
							lookthrough - int_lookthrough)
						
						current_id = int(current_id_float)
						next_id = min(current_id + 1, max_id)
						progress = 1.0 -(next_id - current_id_float)
						
						var past_sample: float = sample_arr[int(iterated_float)]

						allowed_start = keyframes[current_id][0]
						allowed_end = keyframes[current_id][1]
						
						allowed_start2 = keyframes[next_id][0]
						allowed_end2 = keyframes[next_id][1]
						length_mod = float(keyframes[next_id][1] - keyframes[next_id][0])/float(keyframes[current_id][1] - keyframes[current_id][0])

						iterated_float = keyframes[current_id][1]

						iterated_float_next = allowed_start2 + (iterated_float -keyframes[current_id][0])*length_mod
						
						var target: float = lerp(sample_arr[int(iterated_float)], sample_arr[int(iterated_float_next)], progress)
						var tdist: float = steered_point - target
						
						steered_point -= tdist/max(abs(tdist)*live_smoothening, 1.0)
						
						buffer = steered_point + wave_offset
						
						wave_offset += last_buffer - buffer
						steered_point += tdist/max(abs(tdist)*live_smoothening, 1.0)
				else:
					iterated_float += speed
					if iterated_float>=allowed_end:
						var lookthrough: float = min(bake_revtest_interp*kf_size, max_idf)
						var int_lookthrough: int = int(lookthrough)
						var int_lookthrough_advanced: int = min(int(lookthrough) +1, max_id)
						
						var current_id_float: float = lerp(
							arrayed_rev_ids[int_lookthrough],
							arrayed_rev_ids[int_lookthrough_advanced],
							lookthrough - int_lookthrough)
						
						current_id = int(current_id_float)
						next_id = min(current_id + 1, max_id)
						progress = 1.0 -(next_id - current_id_float)
						
						var past_sample: float = sample_arr[int(iterated_float)]

						allowed_start = keyframes[current_id][0]
						allowed_end = keyframes[current_id][1]
						
						allowed_start2 = keyframes[next_id][0]
						allowed_end2 = keyframes[next_id][1]
						length_mod = float(keyframes[next_id][1] - keyframes[next_id][0])/float(keyframes[current_id][1] - keyframes[current_id][0])

						iterated_float = keyframes[current_id][0]

						iterated_float_next = allowed_start2 + (iterated_float -keyframes[current_id][0])*length_mod
						
						var target: float = lerp(sample_arr[int(iterated_float)], sample_arr[int(iterated_float_next)], progress)
						var tdist: float = steered_point - target
						
						steered_point -= tdist/max(abs(tdist)*live_smoothening, 1.0)
						
						buffer = steered_point + wave_offset
						
						wave_offset += last_buffer - buffer
						steered_point += tdist/max(abs(tdist)*live_smoothening, 1.0)

				iterated_float_next = allowed_start2 + (iterated_float -keyframes[current_id][0])*length_mod
				
				var target: float = lerp(sample_arr[int(iterated_float)], sample_arr[int(iterated_float_next)], progress)
				var tdist: float = steered_point - target
				
				steered_point -= tdist/max(abs(tdist)*live_smoothening, 1.0)

				buffer = steered_point + wave_offset
				
				wave_offset = lerp(wave_offset, 0, 1.0/max(baked_chop_prevention, 1.0))

				pb.push_frame(Vector2.ONE*buffer)
				last_buffer = buffer
	#			pb.push_frame(Vector2.ONE*sample_arr[int(iterated_float)])
				to_fill -= 1
				
				if osc_skip<0:
					osc_skip = 1
					oscilloscope.append(buffer)
					if oscilloscope.size()>512:
						oscilloscope.remove(0)
				else:
					osc_skip -= 1
				
		elif baked_runtime_method == 2:
			while to_fill > latency_reduction:
				print_skip += 1
				if print_skip>=100:
					print_skip = 0
				bake_revtest_interp = lerp(bake_revtest_interp, bake_revtest, bake_revtest_interpolation_weight/float(latency_reduction))

				if bake_adapt_pitch:
					speed = bake_revtest_interp*float(max(allowed_end, 128) - allowed_start)/float(keyframes[max_id][1] - keyframes[max_id][0])
				var iterated_float_next: float
				var buffer: float
				if baked_reverse:
					iterated_float -= speed
					if iterated_float<=allowed_start:
						current_id = arrayed_rev_ids[int(min(bake_revtest_interp*kf_size, max_idf))]
						
						var past_sample: float = sample_arr[int(iterated_float)]

						allowed_start = keyframes[current_id][0]
						allowed_end = keyframes[current_id][1]
						
						iterated_float = keyframes[current_id][1]
						buffer = sample_arr[int(iterated_float)] + wave_offset
						wave_offset += last_buffer - buffer
				else:
					iterated_float += speed
					if iterated_float>=allowed_end:
						var lookthrough: float = min(bake_revtest_interp*kf_size, max_idf)
						var int_lookthrough: int = int(lookthrough)
						var int_lookthrough_advanced: int = min(int(lookthrough) +1, max_id)
						
						var current_id_float: float = lerp(
							arrayed_rev_ids[int_lookthrough],
							arrayed_rev_ids[int_lookthrough_advanced],
							lookthrough - int_lookthrough)
						
						current_id = arrayed_rev_ids[int_lookthrough]
						next_id = arrayed_rev_ids[int_lookthrough_advanced]
						progress = lookthrough - int_lookthrough
						var past_sample: float = sample_arr[int(iterated_float)]
	
						print([current_id, next_id, progress, current_id_float])
#						progress = 1
						allowed_start = lerp(keyframes[current_id][0], keyframes[next_id][0], progress)
						allowed_end = lerp(keyframes[current_id][1], keyframes[next_id][1], progress)
						
						iterated_float = lerp(keyframes[current_id][0], keyframes[next_id][0], progress)

						buffer = sample_arr[int(iterated_float)] + wave_offset
						wave_offset += last_buffer - buffer

				buffer = sample_arr[int(iterated_float)] + wave_offset
				wave_offset = lerp(wave_offset, 0, 1.0/max(baked_chop_prevention, 1.0))

				pb.push_frame(Vector2.ONE*buffer)
				last_buffer = buffer
	#			pb.push_frame(Vector2.ONE*sample_arr[int(iterated_float)])
				to_fill -= 1
	
		elif baked_runtime_method == 3:
			var first_sample: Array = rendered_samples[rendered_samples.keys()[rendered_samples.size()-1]]
#			var first_sample: Array = rendered_samples[rendered_samples.keys()[0]]
#			var first_sample: Array = rendered_samples[0]
			var first_sample_size: int = first_sample.size()
			if sample_grain.size()<first_sample_size:
				for i in range(first_sample_size):
					sample_grain.append(0.0)
				sample_size = sample_grain.size()
				print("grain was empty")
			if !render_bufferside_interpolation:
				interpolate_grain(delta)
			fill_buffer_array(pb)
	else:
		while to_fill > latency_reduction:
			
			bake_revtest_interp = lerp(bake_revtest_interp, bake_revtest, bake_revtest_interpolation_weight/float(latency_reduction))
			
			if keyframe_adapt_pitch:
				speed = keyframe_target_pitch*(allowed_end - allowed_start)/(keyframes[keyframes.size()-1][1] - keyframes[keyframes.size()-1][0])
			elif bake_adapt_pitch:
				speed = bake_revtest_interp*(allowed_end - allowed_start)/(keyframes[keyframes.size()-1][1] - keyframes[keyframes.size()-1][0])

			iterated_float += speed
			
			if clipping:
				if speed>0:
					if iterated_float>=allowed_end:
						if compare_next:
							rt_compare_next_delay -= 1
							if rt_compare_next_delay<=0:
								rt_compare_next_delay = compare_next_delay
								use_buffer_clip = !use_buffer_clip
								bufferclip_start = keyframes[selected_keyframe+1][0]
								bufferclip_end = keyframes[selected_keyframe+1][1]
						else:
							use_buffer_clip = false
						if use_buffer_clip:
							allowed_start = bufferclip_start
							allowed_end = bufferclip_end
							iterated_float = bufferclip_start
						else:
							allowed_start = clip_start
							allowed_end = clip_end
							iterated_float = clip_start
						if not keyframe_move_direction == 0:
							if delayed<=0:
								xselected_keyframe(max(selected_keyframe +keyframe_move_direction, 0))
								delayed = keyframe_move_delay
							else:
								delayed -= 1
				else:
					if iterated_float<=allowed_start:
						if compare_next:
							rt_compare_next_delay -= 1
							if rt_compare_next_delay<=0:
								rt_compare_next_delay = compare_next_delay
								use_buffer_clip = !use_buffer_clip
								bufferclip_start = keyframes[selected_keyframe+1][0]
								bufferclip_end = keyframes[selected_keyframe+1][1]
						else:
							use_buffer_clip = false
						if use_buffer_clip:
							allowed_start = bufferclip_start
							allowed_end = bufferclip_end
							iterated_float = bufferclip_end
						else:
							allowed_start = clip_start
							allowed_end = clip_end
							iterated_float = clip_end
						
						if not keyframe_move_direction == 0:
							if delayed<=0:
								xselected_keyframe(max(selected_keyframe +keyframe_move_direction, 0))
								delayed = keyframe_move_delay
							else:
								delayed -= 1
			else:
				if iterated_float>=sample_arr.size():
					iterated_float = speed
				elif iterated_float<=0.0:
					iterated_float = sample_arr.size()-1
			
			pb.push_frame(Vector2.ONE*sample_arr[int(iterated_float)])
			to_fill -= 1

	if not past_revtest_keyframe == current_id:
		past_revtest_keyframe = current_id
		if draw_clip_on_keyframe_switch:
			draw_clip(allowed_start, allowed_end)

	$oscilloscope.clear_points()
	var prog: float
	for i in oscilloscope:
		
		$oscilloscope.add_point(Vector2(prog, i*240))
		
		prog += 2
	
func kickstart(pb: AudioStreamPlayback):
	var to_fill: int = pb.get_frames_available()
	while to_fill > 0:
		pb.push_frame(Vector2.ONE)
		to_fill -= 1

func _ready():
	if render_bufferside_interpolation:
		interpolate_grain(60.0/10.0)
	stream.mix_rate = sample_hz
	playback = get_stream_playback()
	kickstart(playback)
	play()

func _process(delta):
	if !look_direction_until_unexpected_length == 0:
		var cpl: int = clip_end - clip_start
		xset_lookup_values_to_curve(look_direction_use_lookup_curves, false)
		findloop(look_sample + look_direction_until_unexpected_length)
		var cl: int = clip_end - clip_start
		
		var dists: int = abs(cl - cpl)
		
		if dists>look_direction_length_difference_window:
			look_direction_until_unexpected_length = 0
			property_list_changed_notify()
		
	_fill_buffer(playback, delta)

	if render_up:
		if render_keyframes:
			keyframes.append([clip_start, clip_end])
		xfind_similar_next(true)
		xclip_find_zero_crossings(true)
	
			

static func read_samples(stream: AudioStreamSample) -> Array:
	var _samples: Array
	var bytes = stream.data
	for i in len(bytes):
		var b = bytes[i]
		var u = (b + 128) & 0xff
		var s = float(u - 128) / 128.0
		_samples.append(s)
	return _samples
