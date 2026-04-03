package main

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:slice"
import sdl "vendor:sdl2"
import "vendor:stb/image"

ASSET_PATH :: "./assets/magecity.png"
APP_WIDTH :: 800
APP_HEIGHT :: 600
TILE_SIZE: i32 : 32


App :: struct {
	window:           ^sdl.Window,
	renderer:         ^sdl.Renderer,
	texture:          ^sdl.Texture,
	event:            sdl.Event,
	running:          bool,
	tilemap_width:    i32,
	tilemap_height:   i32,
	tilemap_channels: i32,
	data:             []byte,
	frame_buffer:     []byte,
}

app: App

AppError :: enum {
	TextureUpdateError,
}


clear_frame_buffer :: proc() {
	for i in 0 ..< APP_HEIGHT {
		for j in 0 ..< APP_WIDTH {
			app.frame_buffer[i * APP_WIDTH * 4 + j * 4 + 0] = 0
			app.frame_buffer[i * APP_WIDTH * 4 + j * 4 + 1] = 0
			app.frame_buffer[i * APP_WIDTH * 4 + j * 4 + 2] = 0
			app.frame_buffer[i * APP_WIDTH * 4 + j * 4 + 3] = 0
		}
	}
}

render :: proc() -> Maybe(AppError) {
	// the render code and update to frame buffer should be here
	draw_area_rect: sdl.Rect = sdl.Rect {
		x = 0,
		y = 0,
		w = APP_WIDTH,
		h = APP_HEIGHT,
	}
	if sdl.UpdateTexture(
		   app.texture,
		   &draw_area_rect,
		   raw_data(app.frame_buffer),
		   APP_WIDTH * 4,
	   ) !=
	   0 {
		return .TextureUpdateError
	}
	sdl.RenderClear(app.renderer)
	sdl.RenderCopy(app.renderer, app.texture, nil, nil)
	sdl.RenderPresent(app.renderer)

	return nil
}

run :: proc() -> Maybe(AppError) {
	for app.running {
		// poll the events
		quit: for sdl.PollEvent(&app.event) {
			#partial switch app.event.type {
			case .QUIT:
				app.running = false
				break quit
			case .KEYDOWN:
				#partial switch app.event.key.keysym.sym {
				case sdl.Keycode.q:
					app.running = false
					break quit
				}
			case:
			}
		}

		// here will be render operations
		render()
	}

	return nil
}

@(init)
startup :: proc "contextless" () {
	context = runtime.default_context()
	// initialize the sdl2 library
	if sdl.Init(sdl.INIT_EVERYTHING) != 0 {
		fmt.printfln("SDL2 initialization failed: %v\n", sdl.GetError())
		os.exit(1)
	}

	fmt.println("SDL2 initialized.")

	app.window = sdl.CreateWindow(
		"2d Demo",
		sdl.WINDOWPOS_CENTERED,
		sdl.WINDOWPOS_CENTERED,
		APP_WIDTH,
		APP_HEIGHT,
		sdl.WINDOW_BORDERLESS | sdl.WINDOW_SHOWN,
	)
	if app.window == nil {
		fmt.printfln("SDL2 window creation failed: %v\n", sdl.GetError())
		os.exit(1)
	}
	fmt.println("SDL2 window created.")

	app.renderer = sdl.CreateRenderer(app.window, -1, sdl.RENDERER_ACCELERATED)
	if app.renderer == nil {
		fmt.printfln("SDL2 renderer creation failed: %v\n", sdl.GetError())
		os.exit(1)
	}
	fmt.println("SDL2 renderer created.")

	app.texture = sdl.CreateTexture(
		app.renderer,
		sdl.PixelFormatEnum.RGBA8888,
		sdl.TextureAccess.STREAMING,
		800,
		600,
	)
	if app.texture == nil {
		fmt.printfln("SDL2 texture creation failed: %v\n", sdl.GetError())
		os.exit(1)
	}
	fmt.println("SDL2 texture created.")
	// try to load image
	img_data := image.load(
		ASSET_PATH,
		&app.tilemap_width,
		&app.tilemap_height,
		&app.tilemap_channels,
		4,
	)

	if img_data == nil {
		fmt.println("Unable to load tile map.")
		os.exit(1)
	}

	app.data = slice.bytes_from_ptr(img_data, int(app.tilemap_width * app.tilemap_height * 4))
	fmt.println("Tile map loaded.")

	frame_buffer_ok: runtime.Allocator_Error
	app.frame_buffer, frame_buffer_ok = make([]byte, APP_WIDTH * APP_HEIGHT * 4)

	if frame_buffer_ok != nil {
		fmt.println("Error allocating frame buffer.")
		os.exit(1)
	}
	fmt.println("Frame buffer generated.")

	app.running = true
}

@(fini)
shutdown :: proc "contextless" () {
	context = runtime.default_context()
	sdl.DestroyRenderer(app.renderer)
	sdl.DestroyWindow(app.window)
	sdl.Quit()
	fmt.println("SDL2 deinitialized.")
}

main :: proc() {
	run()
}

