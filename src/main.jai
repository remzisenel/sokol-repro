#import "Basic"();

Sokol :: #import "sokol";
using Sokol.log;
using Sokol.gfx;
using Sokol.app;
using Sokol.glue;
using Sokol.time;
using Sokol.imgui;
using Sokol.audio;

sokol_init_callback :: () #c_call {
    push_context {
        setup := sg_desc.{
            environment = xx,force sglue_environment(),
            logger = .{ func = slog_func },
        };
        sg_setup(*setup);

        imgui_desc := simgui_desc_t.{};
        simgui_setup(*imgui_desc);
    }
}

sokol_input :: (event: *sapp_event) #c_call {
    push_context {
        simgui_handle_event(xx,force event);
    }
}

sokol_frame :: () #c_call {
    push_context {
        CLEAR_ACTION :: sg_pass_action.{
            colors[0] = .{
                load_action = .CLEAR,
                clear_value = .{0, 0, 0, 1},
            },
        };

        imgui_frame_desc := simgui_frame_desc_t.{
            width = sapp_width(),
            height = sapp_height(),
            delta_time = sapp_frame_duration(),
            dpi_scale = sapp_dpi_scale(),
        };
        simgui_new_frame(*imgui_frame_desc);

        ImGui :: #import "cImGui";
        using ImGui;
        if Begin("Test") {
            Text("afhjdks");
        }
        End();

        pass := sg_pass.{
            action = CLEAR_ACTION,
            swapchain = xx,force sglue_swapchain(),
        };
        sg_begin_pass(*pass);
        simgui_render();
        sg_end_pass();
        sg_commit();
    }
}

sokol_cleanup :: () #c_call {
    simgui_shutdown();
    sg_shutdown();
}

sokol_app_description : sapp_desc = .{
    init_cb = sokol_init_callback,
    frame_cb = sokol_frame,
    cleanup_cb = sokol_cleanup,
    high_dpi = true,
    icon = .{ sokol_default = true },
    width = 800,
    height = 600,
    window_title = "Sokol",
    logger = .{ func = slog_func },
    event_cb = sokol_input,
};

main :: () {
    sapp_run(*sokol_app_description);
}

quit :: () {
    sapp_request_quit();
}


#if OS == .MACOS {
    // clang compiler generates calls to __isPlatformVersionAtLeast() when Objective-C's @available
    // function is invoked. @available instruction is used within sokol in multiple locations, especially
    // for figuring out Metal backend capabilities. This results in undefined symbol errors as we don't
    // have clang-rt available.
    //
    // The following solution is ported from zig compiler
    //
    // https://github.com/ziglang/zig/pull/10232/files#diff-273822c0bc75bbaa3289f4ff577c35e2de1a9fab721e19cd9e5cf3ae436486f3
    //
    // which in turn was ported from llvm-project 13.0.0 d7b669b3a30345cfcdb2fde2af6f48aa4b94845d
    //
    // https://github.com/llvm/llvm-project/blob/llvmorg-13.0.0/compiler-rt/lib/builtins/os_version_check.c
    //
    // Old versions of clang would instead emit calls to __isOSVersionAtLeast(), which is still
    // supported in clang's compiler-rt implementation today in case anyone tries to link an object file
    // produced with an old clang version. However, this requires dynamically loading frameworks, parsing a
    // system plist file, and generally adds a fair amount of complexity to the implementation and so
    // our implementation differs by simply removing that backwards compatability support. We only use
    // the newer codepath, which merely calls out to the Darwin _availability_version_check API which is
    // available on macOS 10.15+, iOS 13+, tvOS 13+ and watchOS 6+.

    dyld_platform_t :: u32;
    dyld_build_version_t :: struct {
        platform: dyld_platform_t;
        version: u32;
    };

    #program_export
    __isPlatformVersionAtLeast :: (platform: u32, major: u32, minor: u32, subminor: u32) -> s32 #c_call {
        ver := dyld_build_version_t.{
            platform = platform,
            version = ((major & 0xffff) << 16) | ((minor & 0xff) << 8) | (subminor & 0xff),
        };
        return xx _availability_version_check(1, *ver);
    }

    _availability_version_check :: (count: u32, versions: *dyld_build_version_t) -> bool #foreign libc;

    libc :: #system_library "libc";
}