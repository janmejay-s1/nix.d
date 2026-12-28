{ nixpkgs, nixpkgs-wezterm, ...}: 
let
  eachSystem = nixpkgs.lib.genAttrs [ "aarch64-darwin" "x86_64-linux" ];
  perSystem = system:
     let
       p = nixpkgs.legacyPackages.${system};
       pinned = nixpkgs-wezterm.legacyPackages.${system};
       scalyr = p.stdenv.mkDerivation {
         pname = "scalyr-tool";
         version = "fef806e";
         src = p.fetchurl {
           url = "https://raw.githubusercontent.com/scalyr/scalyr-tool/fef806ed02136dd421f51c571fc1a35cd0afd604/scalyr";
           hash = "sha256-Mo91ptRi80ZI0447VMGppSeKPRjAhxV7Cqtva1Lvrfc=";
         };
         dontUnpack = true;
         nativeBuildInputs = [ p.makeWrapper ];
         installPhase = ''
           mkdir -p $out/libexec $out/bin
           install -m644 $src $out/libexec/scalyr.py
           makeWrapper ${p.python3}/bin/python3 $out/bin/scalyr --add-flags $out/libexec/scalyr.py
         '';
       };
       waiting = p.python313Packages.buildPythonPackage rec {
         pname = "waiting";
         version = "1.4.1";
         src = p.python313Packages.fetchPypi {
           inherit pname version;
           hash = "sha256-tkHvOiOC4QHTxOZklNpvxSuCwyXdBK40HgUbDuxvMM0=";
         };
         pyproject = true;
         build-system = [ p.python313Packages.setuptools ];
         doCheck = false;
       };
       work_pkgs = with p; [
            playwright-test
            libossp_uuid
            graphviz
            awscli2
            kubectl
            kubectx
            minikube
            go
            delve
            clang
            k9s
            kubernetes-helm
            grpcurl
            yq
            graphqurl
            visualvm
            unzip
            evcxr
            rustc
            gradle
            openjdk
            protobuf
            lua54Packages.lua
            sqlite
            (google-cloud-sdk.withExtraComponents
             (with google-cloud-sdk.components; [
              gke-gcloud-auth-plugin
             ]))
            ssm-session-manager-plugin
            socat
            pinned.colima
            docker
            docker-compose
            pstree
            jwt-cli
            kubelogin-oidc
          ] ++ (with p.python313Packages; [
            tox
            boto3
            pip
            virtualenv
            yamlcore
            kubernetes
            pysocks
          ]) ++ [ waiting ];
     in {
      inherit work_pkgs;
      shells = {
        amm = p.mkShell {
          packages = [ p.ammonite_2_13 ];
        };

        linux = p.stdenv.mkDerivation {
          name = "dev-shell";

          nativeBuildInputs = with p; [
            pkg-config
            ncurses
            flex
            bison
          ];

          shellHook = ''
            echo Src tarball: ${p.linux.src}
          '';
        };

        c = p.mkShell {
          name = "C dev";
          packages = with p; [
            gcc
            gdb
            cmake
            ninja
            jemalloc
            openssl
            lz4
            clang
            llvmPackages.bintools
            rustup
            openssl
            lldb
            gcc
            gawk
            python3
            flex
          ];
          shellHook = ''
            echo C Dev
          '';
        };

        fdb = p.mkShell {
          name = "FoundationDB";

          packages = with p; [
            cmake
            ninja
            mono
            jemalloc
            openssl
            lz4
          ];

          shellHook = ''
            echo FDB
          '';
        };

        plot = p.mkShell {
          name = "plot";
          hardeningDisable = [ "all" ];
          packages = [
            (p.python3.withPackages (python-pkgs: with python-pkgs; [
              pandas
              requests
              numpy
              seaborn
              matplotlib
            ]))
          ];
        };

        ob = p.mkShell {
          name = "ob";
          hardeningDisable = [ "all" ];
          packages = work_pkgs;
          shellHook = ''
            export NODE_USE_SYSTEM_CA=1
            export KUBECONFIG=$HOME/.kube/ob-config
            export OBS_K8S_SOCKS_PROXY=socks5://localhost:5000
            export AWS_PROFILE=ob
            exec ${if system == "aarch64-darwin" then "/bin/zsh" else "$HOME/.nix-profile/bin/zsh"}
          '';
          buildInputs = [
            p.sbt
          ];
        };

        ob-dev = p.mkShell {
          name = "ob-dv";
          hardeningDisable = [ "all" ];
          packages = work_pkgs;
          shellHook = ''
            export KUBECONFIG=$HOME/.kube/ob-dev-config
            export AWS_PROFILE=ob-dev
            PATH=$PATH:~/ob/app1/common/kubectl-observo
            exec ${if system == "aarch64-darwin" then "/bin/zsh" else "$HOME/.nix-profile/bin/zsh"}
          '';
          buildInputs = [
            p.sbt
          ];
        };

        ob-sites = p.mkShell {
          name = "ob-sites";
          hardeningDisable = [ "all" ];
          packages = work_pkgs;
          shellHook = ''
            export KUBECONFIG=$HOME/.kube/ob-sites-config
            export OBS_K8S_SOCKS_PROXY=socks5://localhost:5000
            export AWS_PROFILE=ob-sites
            exec ${if system == "aarch64-darwin" then "/bin/zsh" else "$HOME/.nix-profile/bin/zsh"}
          '';
          buildInputs = [
            p.sbt
          ];
        };

        s1 = p.mkShell {
          name = "s1";
          hardeningDisable = [ "all" ];
          packages = work_pkgs ++ [
            p.postgresql
            scalyr
          ];
          shellHook = ''
            export NODE_USE_SYSTEM_CA=1
            export KUBECONFIG=$HOME/.kube/eks-config
            . ~/ob/.sec/env.sh
            PATH=$PATH:~/ob/tools
            exec ${if system == "aarch64-darwin" then "/bin/zsh" else "$HOME/.nix-profile/bin/zsh"}
          '';
        };
      };
    };
in {
  devShells = eachSystem (system: (perSystem system).shells);
  workPkgs = eachSystem (system: (perSystem system).work_pkgs);
}
