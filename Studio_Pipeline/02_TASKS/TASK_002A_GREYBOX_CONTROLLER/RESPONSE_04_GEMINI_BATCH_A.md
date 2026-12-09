# Gemini Response (RESPONSE_04_GEMINI_BATCH_A)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 4

## Game/project.godot
Heading: `Game/project.godot`
```Ini, TOML
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; since the parameters that go here are not all obvious.
;
; Format:
;   [section] ; section goes between []
;   param=value ; assign values to parameters

config_version=5

[application]

config/name="Neighborhood Survival"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.3", "GL Compatibility")
config/icon="res://icon.svg"

[autoload]

Tuning="*res://scripts/tuning.gd"
Perf="*res://scripts/perf_logger.gd"

[display]

window/size/viewport_width=1612
window/size/viewport_height=720
window/handheld/orientation=0
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[input_devices]

pointing/emulate_touch_from_mouse=true
pointing/android/enable_pan_and_scale_gestures=false

[physics]

common/physics_ticks_per_second=60

[rendering]

renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
anti_aliasing/quality/msaa_3d=0
```

## Game/configuration/tuning.json
Heading: `Game/configuration/tuning.json`
```JSON
{
  "schema_version": 2,
  "player": {
    "run_speed": {
      "value": 5.5,
      "min": 1.0,
      "max": 15.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "sprint_speed": {
      "value": 7.5,
      "min": 2.0,
      "max": 20.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "accel": {
      "value": 28.0,
      "min": 1.0,
      "max": 100.0,
      "unit": "m/s^2",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "decel": {
      "value": 32.0,
      "min": 1.0,
      "max": 100.0,
      "unit": "m/s^2",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "air_accel": {
      "value": 10.0,
      "min": 0.0,
      "max": 50.0,
      "unit": "m/s^2",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "turn_rate": {
      "value": 12.0,
      "min": 1.0,
      "max": 40.0,
      "unit": "rad/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "jump_velocity": {
      "value": 6.2,
      "min": 1.0,
      "max": 20.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "gravity": {
      "value": 18.0,
      "min": 1.0,
      "max": 50.0,
      "unit": "m/s^2",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "coyote_time": {
      "value": 0.12,
      "min": 0.0,
      "max": 0.5,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "jump_buffer_time": {
      "value": 0.12,
      "min": 0.0,
      "max": 0.5,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "slide_speed": {
      "value": 8.5,
      "min": 2.0,
      "max": 20.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "slide_duration": {
      "value": 0.55,
      "min": 0.1,
      "max": 2.0,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "slide_cooldown": {
      "value": 0.45,
      "min": 0.0,
      "max": 5.0,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "slide_min_speed": {
      "value": 3.0,
      "min": 0.0,
      "max": 12.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "dodge_speed": {
      "value": 9.0,
      "min": 2.0,
      "max": 25.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "dodge_duration": {
      "value": 0.28,
      "min": 0.05,
      "max": 1.5,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "dodge_cooldown": {
      "value": 0.35,
      "min": 0.0,
      "max": 5.0,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "stagger_default": {
      "value": 0.5,
      "min": 0.05,
      "max": 5.0,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "stagger_drag": {
      "value": 8.0,
      "min": 0.0,
      "max": 50.0,
      "unit": "m/s^2",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "idle_speed_threshold": {
      "value": 0.3,
      "min": 0.01,
      "max": 2.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "sprint_enter_intent": {
      "value": 0.85,
      "min": 0.5,
      "max": 1.0,
      "unit": "ratio",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "sprint_exit_intent": {
      "value": 0.75,
      "min": 0.3,
      "max": 0.95,
      "unit": "ratio",
      "source": "TASK_002A",
      "status": "TEST"
    }
  },
  "touch": {
    "deadzone_px": {
      "value": 12.0,
      "min": 0.0,
      "max": 64.0,
      "unit": "px",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "max_radius_px": {
      "value": 110.0,
      "min": 40.0,
      "max": 300.0,
      "unit": "px",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "swipe_min_distance_px": {
      "value": 52.0,
      "min": 16.0,
      "max": 240.0,
      "unit": "px",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "swipe_max_duration_s": {
      "value": 0.35,
      "min": 0.05,
      "max": 1.5,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "swipe_max_angle_deg": {
      "value": 32.0,
      "min": 5.0,
      "max": 45.0,
      "unit": "deg",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "swipe_cooldown_s": {
      "value": 0.18,
      "min": 0.0,
      "max": 1.0,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "look_channel_enabled": {
      "value": false,
      "unit": "bool",
      "source": "TASK_002A",
      "status": "TEST"
    }
  },
  "camera": {
    "debug_look_enabled": {
      "value": false,
      "unit": "bool",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "profiles": {
      "exploration": {
        "distance": {
          "value": 5.0,
          "min": 1.0,
          "max": 15.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "height": {
          "value": 1.5,
          "min": 0.5,
          "max": 5.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "shoulder_offset": {
          "value": 0.0,
          "min": -2.0,
          "max": 2.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_deg": {
          "value": -14.0,
          "min": -80.0,
          "max": 45.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_min_deg": {
          "value": -60.0,
          "min": -85.0,
          "max": 0.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_max_deg": {
          "value": 15.0,
          "min": -30.0,
          "max": 60.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "fov": {
          "value": 70.0,
          "min": 35.0,
          "max": 110.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "follow_rate": {
          "value": 8.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_rate": {
          "value": 5.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_mode": {
          "value": "FOLLOW",
          "allowed": ["FOLLOW", "FIXED", "MANUAL"],
          "unit": "enum",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_distance": {
          "value": 0.0,
          "min": 0.0,
          "max": 12.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_speed_ref": {
          "value": 6.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "m/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_rate": {
          "value": 4.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "blend_time": {
          "value": 0.35,
          "min": 0.0,
          "max": 3.0,
          "unit": "s",
          "source": "TASK_002A",
          "status": "TEST"
        }
      },
      "escape": {
        "distance": {
          "value": 6.0,
          "min": 1.0,
          "max": 15.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "height": {
          "value": 1.8,
          "min": 0.5,
          "max": 5.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "shoulder_offset": {
          "value": 0.0,
          "min": -2.0,
          "max": 2.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_deg": {
          "value": -10.0,
          "min": -80.0,
          "max": 45.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_min_deg": {
          "value": -30.0,
          "min": -85.0,
          "max": 0.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_max_deg": {
          "value": 5.0,
          "min": -30.0,
          "max": 60.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "fov": {
          "value": 75.0,
          "min": 35.0,
          "max": 110.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "follow_rate": {
          "value": 10.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_rate": {
          "value": 6.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_mode": {
          "value": "FIXED",
          "allowed": ["FOLLOW", "FIXED", "MANUAL"],
          "unit": "enum",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_distance": {
          "value": 4.0,
          "min": 0.0,
          "max": 12.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_speed_ref": {
          "value": 6.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "m/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_rate": {
          "value": 4.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "blend_time": {
          "value": 0.35,
          "min": 0.0,
          "max": 3.0,
          "unit": "s",
          "source": "TASK_002A",
          "status": "TEST"
        }
      },
      "combat": {
        "distance": {
          "value": 3.8,
          "min": 1.0,
          "max": 15.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "height": {
          "value": 1.6,
          "min": 0.5,
          "max": 5.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "shoulder_offset": {
          "value": 0.0,
          "min": -2.0,
          "max": 2.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_deg": {
          "value": -8.0,
          "min": -80.0,
          "max": 45.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_min_deg": {
          "value": -60.0,
          "min": -85.0,
          "max": 0.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_max_deg": {
          "value": 15.0,
          "min": -30.0,
          "max": 60.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "fov": {
          "value": 62.0,
          "min": 35.0,
          "max": 110.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "follow_rate": {
          "value": 10.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_rate": {
          "value": 8.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_mode": {
          "value": "FOLLOW",
          "allowed": ["FOLLOW", "FIXED", "MANUAL"],
          "unit": "enum",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_distance": {
          "value": 0.0,
          "min": 0.0,
          "max": 12.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_speed_ref": {
          "value": 6.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "m/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_rate": {
          "value": 4.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "blend_time": {
          "value": 0.25,
          "min": 0.0,
          "max": 3.0,
          "unit": "s",
          "source": "TASK_002A",
          "status": "TEST"
        }
      },
      "horror": {
        "distance": {
          "value": 3.2,
          "min": 1.0,
          "max": 15.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "height": {
          "value": 1.4,
          "min": 0.5,
          "max": 5.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "shoulder_offset": {
          "value": 0.0,
          "min": -2.0,
          "max": 2.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_deg": {
          "value": -6.0,
          "min": -80.0,
          "max": 45.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_min_deg": {
          "value": -60.0,
          "min": -85.0,
          "max": 0.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "pitch_max_deg": {
          "value": 15.0,
          "min": -30.0,
          "max": 60.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "fov": {
          "value": 58.0,
          "min": 35.0,
          "max": 110.0,
          "unit": "deg",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "follow_rate": {
          "value": 6.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_rate": {
          "value": 4.0,
          "min": 0.5,
          "max": 30.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "yaw_mode": {
          "value": "FOLLOW",
          "allowed": ["FOLLOW", "FIXED", "MANUAL"],
          "unit": "enum",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_distance": {
          "value": 0.0,
          "min": 0.0,
          "max": 12.0,
          "unit": "m",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_speed_ref": {
          "value": 6.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "m/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "look_ahead_rate": {
          "value": 4.0,
          "min": 0.5,
          "max": 20.0,
          "unit": "1/s",
          "source": "TASK_002A",
          "status": "TEST"
        },
        "blend_time": {
          "value": 0.5,
          "min": 0.0,
          "max": 3.0,
          "unit": "s",
          "source": "TASK_002A",
          "status": "TEST"
        }
      }
    }
  },
  "modes": {
    "exploration": {
      "speed_mult": {
        "value": 1.0,
        "min": 0.2,
        "max": 2.0,
        "unit": "ratio",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "sprint_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "jump_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "slide_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "dodge_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      }
    },
    "escape": {
      "speed_mult": {
        "value": 1.1,
        "min": 0.2,
        "max": 2.0,
        "unit": "ratio",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "sprint_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "jump_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "slide_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "dodge_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      }
    },
    "combat": {
      "speed_mult": {
        "value": 0.85,
        "min": 0.2,
        "max": 2.0,
        "unit": "ratio",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "sprint_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "jump_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "slide_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "dodge_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      }
    },
    "horror": {
      "speed_mult": {
        "value": 0.6,
        "min": 0.2,
        "max": 2.0,
        "unit": "ratio",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "sprint_enabled": {
        "value": false,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "jump_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "slide_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      },
      "dodge_enabled": {
        "value": true,
        "unit": "bool",
        "source": "TASK_002A",
        "status": "TEST"
      }
    }
  },
  "escape": {
    "forward_speed": {
      "value": 6.0,
      "min": 1.0,
      "max": 20.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "lateral_speed": {
      "value": 5.0,
      "min": 1.0,
      "max": 15.0,
      "unit": "m/s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "half_width": {
      "value": 7.0,
      "min": 1.5,
      "max": 30.0,
      "unit": "m",
      "source": "TASK_002A",
      "status": "TEST"
    }
  },
  "ui": {
    "min_touch_dp": {
      "value": 48,
      "min": 44,
      "max": 96,
      "unit": "dp",
      "source": "DEC-012",
      "status": "TEST"
    },
    "cutout_margin_dp": {
      "value": 8,
      "min": 0,
      "max": 32,
      "unit": "dp",
      "source": "DEC-012",
      "status": "TEST"
    },
    "fallback_dpi": {
      "value": 320,
      "min": 120,
      "max": 640,
      "unit": "dpi",
      "source": "TECNO_BG6_ADB",
      "status": "TEST"
    },
    "watermark_alpha": {
      "value": 0.55,
      "min": 0.1,
      "max": 1.0,
      "unit": "ratio",
      "source": "BUILD-1",
      "status": "TEST"
    }
  },
  "perf": {
    "frame_budget_ms": {
      "value": 33.3,
      "min": 8.0,
      "max": 100.0,
      "unit": "ms",
      "source": "TECNO_BG6_ADB",
      "status": "TEST"
    },
    "test_duration_s": {
      "value": 600,
      "min": 10,
      "max": 3600,
      "unit": "s",
      "source": "TASK_002A",
      "status": "TEST"
    },
    "hitch_ms": {
      "value": 50.0,
      "min": 16.7,
      "max": 250.0,
      "unit": "ms",
      "source": "TASK_002A",
      "status": "TEST"
    }
  },
  "system": {
    "default_res_height": {
      "value": 576,
      "min": 324,
      "max": 720,
      "unit": "px",
      "source": "DEC-012",
      "status": "TEST"
    }
  }
}
```

## Game/resources/camera_profile.gd
Heading: `Game/resources/camera_profile.gd`
```GDScript
class_name CameraProfile
extends Resource

@export var profile_name: String = "exploration"
@export var distance: float = 5.0
@export var height: float = 1.5
@export var shoulder_offset: float = 0.0
@export var pitch_deg: float = -14.0
@export var pitch_min_deg: float = -60.0
@export var pitch_max_deg: float = 15.0
@export var fov: float = 70.0
@export var follow_rate: float = 8.0
@export var yaw_rate: float = 5.0
@export var yaw_mode: String = "FOLLOW"
@export var look_ahead_distance: float = 0.0
@export var look_ahead_speed_ref: float = 6.0
@export var look_ahead_rate: float = 4.0
@export var blend_time: float = 0.35


static func _unwrap(d: Dictionary, key: String, fallback: Variant) -> Variant:
	if not d.has(key):
		return fallback
	var entry: Variant = d[key]
	if entry is Dictionary and (entry as Dictionary).has("value"):
		return (entry as Dictionary)["value"]
	return entry


static func from_dict(id_name: String, d: Dictionary) -> CameraProfile:
	var profile := CameraProfile.new()
	profile.profile_name = id_name
	profile.distance = float(_unwrap(d, "distance", profile.distance))
	profile.height = float(_unwrap(d, "height", profile.height))
	profile.shoulder_offset = float(_unwrap(d, "shoulder_offset", profile.shoulder_offset))
	profile.pitch_deg = float(_unwrap(d, "pitch_deg", profile.pitch_deg))
	profile.pitch_min_deg = float(_unwrap(d, "pitch_min_deg", profile.pitch_min_deg))
	profile.pitch_max_deg = float(_unwrap(d, "pitch_max_deg", profile.pitch_max_deg))
	profile.fov = float(_unwrap(d, "fov", profile.fov))
	profile.follow_rate = float(_unwrap(d, "follow_rate", profile.follow_rate))
	profile.yaw_rate = float(_unwrap(d, "yaw_rate", profile.yaw_rate))
	profile.yaw_mode = str(_unwrap(d, "yaw_mode", profile.yaw_mode))
	profile.look_ahead_distance = float(_unwrap(d, "look_ahead_distance", profile.look_ahead_distance))
	profile.look_ahead_speed_ref = float(_unwrap(d, "look_ahead_speed_ref", profile.look_ahead_speed_ref))
	profile.look_ahead_rate = float(_unwrap(d, "look_ahead_rate", profile.look_ahead_rate))
	profile.blend_time = float(_unwrap(d, "blend_time", profile.blend_time))
	return profile
```

## Game/resources/movement_constraint.gd
Heading: `Game/resources/movement_constraint.gd`
```GDScript
class_name MovementConstraint
extends Resource

@export var lock_heading: bool = false
@export var use_lateral_bounds: bool = false
@export var forward_axis: Vector3 = Vector3.FORWARD
@export var forward_speed: float = 0.0
@export var lateral_axis: Vector3 = Vector3.RIGHT
@export var lateral_speed: float = 0.0
@export var lateral_min: float = 0.0
@export var lateral_max: float = 0.0
@export var path_origin: Vector3 = Vector3.ZERO


static func unbounded() -> MovementConstraint:
	return MovementConstraint.new()


func is_constrained() -> bool:
	return lock_heading or use_lateral_bounds
```
