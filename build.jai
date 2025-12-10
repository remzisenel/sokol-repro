OUTPUT_ROOT :: "bin/";

#run,stallable {
    build();
}

build :: () {
    current_workspace := get_current_workspace();
    set_build_options_dc(.{do_output = false}, current_workspace);

    current_build_options := get_build_options(current_workspace);

    // complete common build operations for all platforms first
    import_paths: [..]string;
    array_add(*import_paths, ..get_build_options(current_workspace).import_path);
    current_build_options.import_path = import_paths;

    assert(set_working_directory(#filepath), "error changing working dir.");

    // create the common output dir
    assert(make_directory_if_it_does_not_exist(OUTPUT_ROOT, recursive = true), "error creating output dir.");

    // do a native build since no other build was selected
    workspace := compiler_create_workspace("Sokol");
    options := get_build_options(workspace);
    options.output_path = OUTPUT_ROOT;
    options.output_type = .EXECUTABLE;
    options.output_executable_name = "sokol";
    options.temporary_storage_size = 1048576;
    options.import_path = current_build_options.import_path;

    set_build_options(options, workspace);

    files := file_list("src", recursive = true);
    for file: files {
        if !ends_with(file, ".jai") {
            continue;
        }

        add_build_file(file, workspace);
    }
}

#import "Basic";
#import "Compiler";
#import "File";
#import "File_Utilities";
#import "String";