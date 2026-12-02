class_name MovementTuning
extends Resource
## Every number that shapes how the courier moves. Edit the .tres in the
## inspector to tune feel without touching code. Units: pixels and seconds.

@export_group("Run")
@export var max_run_speed: float = 430.0
@export var ground_accel: float = 3200.0
@export var ground_decel: float = 4200.0
## Used when input points against current velocity (snappy turnarounds).
@export var turn_accel: float = 6000.0

@export_group("Air")
@export var air_accel: float = 2100.0
## Low air drag: momentum is preserved when the stick is released mid-air.
@export var air_decel: float = 500.0
@export var air_turn_accel: float = 3000.0
@export var gravity: float = 2600.0
## Extra gravity while falling, for a snappier arc.
@export var fall_gravity_mult: float = 1.35
@export var max_fall_speed: float = 1300.0

@export_group("Jump")
@export var jump_height: float = 150.0
## Upward speed is multiplied by this when jump is released early.
@export_range(0.0, 1.0) var jump_cut_mult: float = 0.45
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12
## Reduced gravity near the apex while jump is held: a little hang time.
@export var apex_speed_threshold: float = 120.0
@export var apex_gravity_mult: float = 0.6

@export_group("Slide")
@export var slide_min_entry_speed: float = 200.0
@export var slide_boost_speed: float = 580.0
@export var slide_friction: float = 340.0
@export var slide_min_time: float = 0.25
@export var slide_max_time: float = 0.85
@export var slide_exit_speed: float = 150.0
## Minimum speed while something low overhead prevents standing up.
@export var slide_blocked_speed: float = 340.0
## Horizontal speed multiplier when jumping out of a slide.
@export var slide_jump_boost: float = 1.15

@export_group("Wall")
@export var wall_run_min_speed: float = 240.0
@export var wall_run_up_speed: float = 640.0
@export var wall_run_duration: float = 0.42
@export var wall_run_gravity_mult: float = 0.5
@export var wall_slide_max_speed: float = 210.0
@export var wall_jump_speed: Vector2 = Vector2(470.0, 820.0)
## After a wall-jump, steering back toward the wall is ignored briefly.
@export var wall_jump_lock_time: float = 0.16
## Grace window after leaving a wall during which a wall-jump still works.
@export var wall_coyote_time: float = 0.1

@export_group("Vault & ledge")
@export var vault_min_speed: float = 200.0
@export var vault_max_height: float = 58.0
@export var vault_min_height: float = 14.0
@export var vault_clearance: float = 14.0
@export var ledge_grab_reach: float = 36.0
@export var ledge_climb_time: float = 0.24

@export_group("Landing")
## Landing faster than this while holding a direction triggers a roll.
@export var roll_land_speed: float = 1000.0
@export var roll_time: float = 0.32
@export var hard_land_time: float = 0.12
@export_range(0.0, 1.0) var hard_land_control: float = 0.35


func jump_velocity() -> float:
	return sqrt(2.0 * gravity * jump_height)
