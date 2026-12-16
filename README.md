<div align="left" style="position: relative;">
<h1>MATLAB URDF Builder</h1>
<p align="left">
	A MATLAB toolkit for programmatically creating, modifying, and managing URDF (Unified Robot Description Format) files. This library provides an object-oriented interface for robot model construction and manipulation.
</p>
<p align="left">
	<img src="https://img.shields.io/github/license/artineering/robotBuilder_matlab?style=default&logo=opensourceinitiative&logoColor=white&color=0080ff" alt="license">
	<img src="https://img.shields.io/github/last-commit/artineering/robotBuilder_matlab?style=default&logo=git&logoColor=white&color=0080ff" alt="last-commit">
	<img src="https://img.shields.io/github/languages/top/artineering/robotBuilder_matlab?style=default&color=0080ff" alt="repo-top-language">
	<img src="https://img.shields.io/github/languages/count/artineering/robotBuilder_matlab?style=default&color=0080ff" alt="repo-language-count">
</p>
<p align="left"><!-- default option, no dependency badges. -->
</p>
<p align="left">
	<!-- default option, no dependency badges. -->
</p>
</div>
<br clear="right">

##  Table of Contents

- [ Overview](#overview)
- [ Project Structure](#project-structure)
- [ Getting Started](#getting-started)
  - [ Prerequisites](#prerequisites)
  - [ Installation](#installation)
  - [ Usage](#usage)
  - [ Building a detailed robot](#building-a-detailed-robot)
  - [ Reading and editing an existing URDF](#reading-and-editing-an-existing-urdf)
  - [ Using the robot in MATLAB and Simulink](#using-the-robot-in-matlab-and-simulink)
  - [ Reusing components](#reusing-components)
  - [ Running the tests](#running-the-tests)
  - [ Notes on the code](#notes-on-the-code)
- [ Contributing](#contributing)
- [ License](#license)
- [ Citing](#citing)

---

##  Overview

robotBuilder writes detailed URDF robot descriptions from MATLAB code, reads existing URDF files back into objects you can edit, and checks them the way ROS tools do. The files it writes load in ROS 2 (`check_urdf`, `robot_state_publisher`), Gazebo, and MATLAB (`importrobot`, `smimport`).

- **Every part of a URDF**
  - Links with any number of visuals and collisions, and an inertial
  - Shapes: box, cylinder, sphere, mesh (with scale)
  - Materials with color or texture, defined once on the robot and used by name
  - Joints of every type (revolute, continuous, prismatic, fixed, floating, planar) with origin, axis, limit, dynamics, safety controller, calibration and mimic
  - ros_control transmissions
  - Gazebo blocks with properties and plugins
- **Inertia helpers**: compute a solid box, cylinder or sphere's inertia tensor from its mass (`link.setInertialFromShape`)
- **Validation**: `robot.validate()` reports what URDF parsers reject (missing links, two parents, loops, missing limits, bad geometry, undefined materials) and what loads but simulates badly (moving links with no mass, impossible inertia tensors, an inertial on the root link)
- **Reading and comparing**: `urdf.Robot.buildFromURDF(file)` reads any URDF, keeping elements it does not model as generic tags; `urdf.util.compareURDF` compares two files ignoring element order
- **Reusable components**: define a part once with parameters, then place several instances with their own values, attached where you want them

---

##  Project Structure

```sh
└── robotBuilder_matlab/
    ├── +urdf
    │   ├── +joints        Revolute, Continuous, Prismatic, Fixed, Floating, Planar
    │   ├── +shapes        Box, Cylinder, Sphere, Mesh
    │   ├── +util          reading, writing, validation, comparison, helpers
    │   ├── Robot.m        the robot: links, joints, materials, transmissions, Gazebo blocks
    │   ├── Link.m         a link with visuals, collisions and an inertial
    │   ├── Joint.m        base class for the joint types
    │   ├── Visual.m, Collision.m, Geometry.m, Origin.m, Axis.m
    │   ├── Inertial.m, Material.m, Transmission.m, Gazebo.m
    │   ├── Component.m    reusable part with parameters
    │   └── URDFTag.m      generic XML element every class builds on
    ├── examples
    │   ├── buildRoverRobot.m         detailed example robot
    │   ├── werobot_rover.urdf        its output, checked in
    │   ├── buildBadArmRobot.m        example arm with deliberate design mistakes
    │   ├── werobot_bad_arm.urdf      its output, checked in
    │   └── werobot_rover_description/meshes/camera_body.stl
    ├── tests              matlab.unittest tests
    ├── buildfile.m        buildtool tasks: check, test
    └── minion.mlx         early live script example, written for the old API (does not run as is)
```

---
##  Getting Started

###  Prerequisites

- MATLAB. The tests run on R2024b in CI; `buildtool` needs R2023b or newer. The library avoids newer language features so it should also run on older releases, but those are not tested.
- No toolboxes are needed to build, read, validate or write URDF files.
- Robotics System Toolbox, only for `urdf.util.toRigidBodyTree` / `importrobot`
- Simscape Multibody, only for `smimport`

###  Installation

Pick one:

- **Add-On Explorer**: in MATLAB, open **Add-Ons > Get Add-Ons**, search for MATLAB URDF Builder and click **Add**. MATLAB puts it on the path for you.
- **Download**: get the zip from [File Exchange](https://www.mathworks.com/matlabcentral/fileexchange/) or from the [latest GitHub release](https://github.com/artineering/robotBuilder_matlab/releases/latest), and unzip it.
- **Clone**:
  ```bash
  git clone https://github.com/artineering/robotBuilder_matlab.git
  ```

If you downloaded or cloned it, add the top folder to the MATLAB path. Only that folder is needed, because the code lives in the `+urdf` package inside it:

```matlab
addpath('/path/to/robotBuilder_matlab');
addpath('/path/to/robotBuilder_matlab/examples');   % only to run the example robots
```

Check that it works:

```matlab
robot = buildRoverRobot();
robot.validate();    % prints "Robot 'werobot_rover' is valid ..."
```

###  Usage

Units are meters, kilograms and radians. An origin is the position `xyz` and the rotation `rpy` (roll, pitch, yaw) of a frame relative to its parent. Pass `[x y z]` for a position only, or `urdf.Origin.at([x y z], [roll pitch yaw])`.

### Building a detailed robot

```matlab
robot = urdf.Robot('arm');
robot.addMaterial('blue', 'Color', [0.1 0.3 0.8 1]);

base = robot.addLink('base_link');
base.addVisual(urdf.shapes.Cylinder(0.1, 0.05), 'Material', 'blue');

upper = robot.addLink('upper_arm');
box = urdf.shapes.Box([0.05 0.05 0.3]);
upper.addVisual(box, 'Origin', [0 0 0.15], 'Material', 'blue');
upper.addCollision(box, 'Origin', [0 0 0.15]);
upper.setInertialFromShape(0.5, box, [0 0 0.15]);   % mass in kg, inertia computed

robot.addJoint(urdf.joints.Revolute('shoulder', 'base_link', 'upper_arm', ...
    -pi/2, pi/2, 5, 1, ...                          % lower, upper, effort, velocity
    'Origin', [0 0 0.025], 'Axis', [0 1 0], ...
    'Dynamics', struct('damping', 0.1, 'friction', 0), ...
    'SafetyController', struct('soft_lower_limit', -1.5, 'soft_upper_limit', 1.5, ...
                               'k_position', 15, 'k_velocity', 10)));

robot.addTransmission(urdf.Transmission('shoulder_trans', 'shoulder', 'shoulder_motor', ...
    'MechanicalReduction', 50));
robot.addGazebo('upper_arm').addProperty('material', 'Gazebo/Blue');

robot.validate();               % prints problems, or "Robot 'arm' is valid ..."
robot.describe();               % prints the kinematic tree
robot.write('arm.urdf');
```

`examples/buildRoverRobot.m` builds a complete differential-drive rover with a pan-tilt camera, a mesh visual, transmissions and a Gazebo diff-drive plugin.

`examples/buildBadArmRobot.m` builds a small arm with nine deliberate design mistakes, each marked in the code with its fix: reversed joint limits, a transmission naming a joint that does not exist, an inertial on the root link, a moving link without an inertial, a center of mass and an inertia given in millimetres, a millimetre mesh with scale 1, two fingers in the same place and a link without a collision. `validate()` finds four of them; the rest need a 3D check, such as the robot viewer's problems view. Open `examples/werobot_bad_arm.urdf` there to see all nine.

### Reading and editing an existing URDF

```matlab
robot = urdf.Robot.buildFromURDF('existing_robot.urdf');
robot.getJoint('elbow').setLimit('effort', 20, 'velocity', 2);
[isValid, issues] = robot.validate();   % issues(k).severity, issues(k).message
robot.write('edited_robot.urdf');
```

### Using the robot in MATLAB and Simulink

```matlab
tree = urdf.util.toRigidBodyTree(robot);     % Robotics System Toolbox
robot.write('arm.urdf'); smimport('arm.urdf') % Simscape Multibody
```

For meshes referenced as `package://...`, pass the folder that holds the package: `urdf.util.toRigidBodyTree(robot, 'MeshPath', {folder})`.

### Reusing components

```matlab
wheel = urdf.Component('wheel');
tyre = wheel.addLink('tyre');
shape = urdf.shapes.Cylinder(0.05, 0.03);
tyre.addVisual(shape);
tyre.addCollision(shape);
tyre.setInertialFromShape(0.2, shape);
wheel.addParameter('radius', 0.05, 'tyre.visual.geometry.cylinder.radius');

robot = urdf.Robot('cart');
robot.addLink('base');
wheel.createInstance(robot, 'left', struct(), 'AttachTo', 'base', ...
    'Origin', urdf.Origin.at([0 0.17 0], [-pi/2 0 0]));
wheel.createInstance(robot, 'right', struct('radius', 0.07), 'AttachTo', 'base', ...
    'Origin', urdf.Origin.at([0 -0.17 0], [-pi/2 0 0]));
```

Each instance's links, joints and transmissions are renamed with the instance name (`left_tyre`), and `AttachTo` adds a fixed joint (`left_attach_joint`) from that link to the component's root link (or the link set with `setAttachPoint`).

### Running the tests

```matlab
buildtool            % code checks, then tests
runtests('tests')    % tests only
```

GitHub Actions runs `buildtool check test` on MATLAB R2024b for every pull request and every push to `main`. The two tests that convert to a `rigidBodyTree` are skipped when Robotics System Toolbox is not installed.

### Notes on the code

The library avoids `arguments` blocks, `string` and `dictionary` so that building, validating and writing robots also runs in GNU Octave, which makes it possible to check changes without a MATLAB license. Reading URDF files, comparing them and creating component instances use MATLAB's `xmlread`, which Octave does not have, so those need MATLAB. The old calls `Origin(roll, pitch, yaw, x, y, z)`, `setLimits`, `setEffort`, `setVelocity`, `addVisualComponent` and `urdf.util.writeToURDFFile` still work.

---

##  Contributing

- **💬 [Join the Discussions](https://github.com/artineering/robotBuilder_matlab/discussions)**: Share your insights, provide feedback, or ask questions.
- **🐛 [Report Issues](https://github.com/artineering/robotBuilder_matlab/issues)**: Submit bugs found or log feature requests for the `robotBuilder_matlab` project.
- **💡 [Submit Pull Requests](https://github.com/artineering/robotBuilder_matlab/pulls)**: Review open PRs, and submit your own PRs.

<details closed>
<summary>Contributing Guidelines</summary>

1. **Fork the Repository**: Start by forking the project repository to your github account.
2. **Clone Locally**: Clone your fork to your local machine using a git client.
   ```sh
   git clone https://github.com/<your-username>/robotBuilder_matlab
   ```
3. **Create a New Branch**: Always work on a new branch, giving it a descriptive name.
   ```sh
   git checkout -b new-feature-x
   ```
4. **Make Your Changes**: Develop and test your changes locally, and run `buildtool` before you push.
5. **Commit Your Changes**: Commit with a clear message describing your updates.
   ```sh
   git commit -m 'Implemented new feature x.'
   ```
6. **Push to github**: Push the changes to your forked repository.
   ```sh
   git push origin new-feature-x
   ```
7. **Submit a Pull Request**: Create a PR against the original project repository. Clearly describe the changes and their motivations.
8. **Review**: Once your PR is reviewed and approved, it will be merged into the main branch. Congratulations on your contribution!
</details>

<details closed>
<summary>Contributor Graph</summary>
<br>
<p align="left">
   <a href="https://github.com/artineering/robotBuilder_matlab/graphs/contributors">
      <img src="https://contrib.rocks/image?repo=artineering/robotBuilder_matlab">
   </a>
</p>
</details>

---

##  License

This project is licensed under the Apache 2.0 License - see the LICENSE file for details.

---

## Citing

If you use this software in your research, please cite:
```
@software{robotbuilder_matlab,
  title={MATLAB URDF Builder},
  author={Siddharth Vaghela},
  year={2024},
  url={https://github.com/artineering/robotBuilder_matlab}
}
```
