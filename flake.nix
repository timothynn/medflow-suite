# flake.nix
{
  description = "MedFlow Suite - Healthcare Management System";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };

        # Node.js version
        nodejs = pkgs.nodejs_20;

        # Project dependencies
        buildInputs = with pkgs; [
          nodejs
          nodePackages.pnpm
          nodePackages.typescript
          nodePackages.typescript-language-server
          nodePackages.eslint
          nodePackages.prettier
          
          # Database tools
          postgresql_15
          prisma-engines
          
          # Git
          git
          
          # Build tools
          openssl
          pkg-config
          
          # Optional: Docker for containerization
          # docker
          # docker-compose
        ];

        # Development shell
        shellHook = ''
          echo "🏥 MedFlow Suite Development Environment"
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
          echo "Node.js: $(node --version)"
          echo "pnpm: $(pnpm --version)"
          echo "PostgreSQL: $(postgres --version | head -n1)"
          echo ""
          echo "Available commands:"
          echo "  pnpm install       - Install dependencies"
          echo "  pnpm dev          - Start development server"
          echo "  pnpm build        - Build for production"
          echo "  pnpm db:migrate   - Run database migrations"
          echo "  pnpm db:studio    - Open Prisma Studio"
          echo "  pnpm db:seed      - Seed database"
          echo ""
          echo "Setup checklist:"
          echo "  1. Copy .env.example to .env.local"
          echo "  2. Configure database connection"
          echo "  3. Run: pnpm install"
          echo "  4. Run: pnpm db:migrate"
          echo "  5. Run: pnpm dev"
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
          echo ""

          # Set up PostgreSQL if needed
          export PGDATA="$PWD/.postgres"
          export PGHOST="$PGDATA"
          
          # Set up Prisma
          export PRISMA_QUERY_ENGINE_LIBRARY="${pkgs.prisma-engines}/lib/libquery_engine.node"
          export PRISMA_QUERY_ENGINE_BINARY="${pkgs.prisma-engines}/bin/query-engine"
          export PRISMA_SCHEMA_ENGINE_BINARY="${pkgs.prisma-engines}/bin/schema-engine"
          export PRISMA_INTROSPECTION_ENGINE_BINARY="${pkgs.prisma-engines}/bin/introspection-engine"
          export PRISMA_FMT_BINARY="${pkgs.prisma-engines}/bin/prisma-fmt"

          # Helpful aliases
          alias dev="pnpm dev"
          alias build="pnpm build"
          alias db:migrate="pnpm prisma migrate dev"
          alias db:studio="pnpm prisma studio"
          alias db:push="pnpm prisma db push"
          alias db:seed="pnpm prisma db seed"
          alias db:reset="pnpm prisma migrate reset"
          alias gen="pnpm prisma generate"
          alias format="pnpm prettier --write ."
          alias lint="pnpm next lint"
          alias type-check="pnpm tsc --noEmit"
        '';

      in
      {
        # Development shell
        devShells.default = pkgs.mkShell {
          inherit buildInputs shellHook;

          # Environment variables for development
          env = {
            PRISMA_SKIP_POSTINSTALL_GENERATE = "true";
          };
        };

        # Package definition (for building)
        packages.default = pkgs.buildNpmPackage rec {
          pname = "medflow-suite";
          version = "1.0.0";

          src = ./.;

          npmDepsHash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="; # Update this after first build

          nativeBuildInputs = with pkgs; [
            nodejs
            nodePackages.pnpm
            prisma-engines
          ];

          preBuild = ''
            export PRISMA_QUERY_ENGINE_LIBRARY="${pkgs.prisma-engines}/lib/libquery_engine.node"
            export PRISMA_QUERY_ENGINE_BINARY="${pkgs.prisma-engines}/bin/query-engine"
            export PRISMA_SCHEMA_ENGINE_BINARY="${pkgs.prisma-engines}/bin/schema-engine"
            export PRISMA_INTROSPECTION_ENGINE_BINARY="${pkgs.prisma-engines}/bin/introspection-engine"
            export PRISMA_FMT_BINARY="${pkgs.prisma-engines}/bin/prisma-fmt"
            
            pnpm prisma generate
          '';

          buildPhase = ''
            pnpm run build
          '';

          installPhase = ''
            mkdir -p $out
            cp -r .next $out/
            cp -r public $out/
            cp -r node_modules $out/
            cp package.json $out/
          '';

          meta = with pkgs.lib; {
            description = "Healthcare Appointment & Patient Management System";
            homepage = "https://github.com/yourusername/medflow-suite";
            license = licenses.mit;
            maintainers = [ ];
          };
        };

        # Docker image (optional)
        packages.docker = pkgs.dockerTools.buildImage {
          name = "medflow-suite";
          tag = "latest";

          config = {
            Cmd = [ "${nodejs}/bin/node" ".next/standalone/server.js" ];
            ExposedPorts = {
              "3000/tcp" = {};
            };
            Env = [
              "NODE_ENV=production"
              "PORT=3000"
            ];
          };
        };

        # Formatter
        formatter = pkgs.nixpkgs-fmt;

        # Apps for easy execution
        apps = {
          dev = {
            type = "app";
            program = "${pkgs.writeShellScript "dev" ''
              ${nodejs}/bin/pnpm dev
            ''}";
          };

          build = {
            type = "app";
            program = "${pkgs.writeShellScript "build" ''
              ${nodejs}/bin/pnpm build
            ''}";
          };

          start = {
            type = "app";
            program = "${pkgs.writeShellScript "start" ''
              ${nodejs}/bin/pnpm start
            ''}";
          };
        };
      }
    );
}
