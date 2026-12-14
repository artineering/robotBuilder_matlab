function plan = buildfile
%BUILDFILE Build tasks for robotBuilder (MATLAB R2023b or newer).
%   buildtool          % runs check, then test
%   buildtool test     % tests only

    import matlab.buildtool.tasks.CodeIssuesTask
    import matlab.buildtool.tasks.TestTask

    plan = buildplan(localfunctions);
    plan("check") = CodeIssuesTask(["+urdf", "examples", "tests"]);
    plan("test") = TestTask("tests");
    plan.DefaultTasks = ["check", "test"];
end
