#!/bin/bash

# Express + TypeScript Setup Script
# Usage: ./setup-express-ts.sh [project-name]

PROJECT_NAME=${1:-express-ts-app}

echo "🚀 Creating Express + TypeScript project: $PROJECT_NAME"

# Create project directory
mkdir -p "$PROJECT_NAME"
cd "$PROJECT_NAME"

# Initialize npm project
echo "📦 Initializing npm project..."
npm init -y

# Install dependencies
echo "📥 Installing dependencies..."
npm install express
npm install -D typescript @types/node @types/express ts-node nodemon tsx --save-dev

# Create tsconfig.json
echo "⚙️  Creating tsconfig.json..."
cat >tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "lib": ["ES2020"],
    "outDir": "./dist",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "moduleResolution": "node"
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules"]
}
EOF

echo "Installing Prisma ORM"
#Start prisma
npx tsc --init
npm install prisma @types/node @types/pg --save-dev
npm install @prisma/client @prisma/adapter-pg pg dotenv
npx prisma init --datasource-provider postgresql --output ../generated/prisma

# Create src directory and main file
echo "📁 Creating project structure..."
mkdir -p src
mkdir -p src/lib

echo "Running npx prisma generate"

npx prisma generate
cat >src/lib/prisma.ts <<'EOF'
import "dotenv/config";
import { PrismaPg } from '@prisma/adapter-pg'
import { PrismaClient } from '../generated/prisma/client'

const connectionString = `${process.env.DATABASE_URL}`

const adapter = new PrismaPg({ connectionString })
const prisma = new PrismaClient({ adapter })

export { prisma }
EOF

# Create main Express app
cat >src/index.ts <<'EOF'
import express, { Request, Response } from 'express';

const app = express();
const port = process.env.PORT || 3000;

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Routes
app.get('/', (req: Request, res: Response) => {
  res.json({ message: 'Hello from Express + TypeScript!' });
});

app.get('/health', (req: Request, res: Response) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Start server
app.listen(port, () => {
  console.log(`🚀 Server running at http://localhost:${port}`);
});
EOF

# Update package.json scripts
echo "📝 Updating package.json scripts..."
npx json -I -f package.json -e 'this.scripts={
  "dev": "nodemon src/index.ts",
  "build": "tsc",
  "start": "node dist/index.js",
  "type-check": "tsc --noEmit"
}' 2>/dev/null || {
  # Fallback if json command not available
  node -e "
    const fs = require('fs');
    const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
    pkg.scripts = {
      'dev': 'nodemon src/index.ts',
      'build': 'tsc',
      'start': 'node dist/index.js',
      'type-check': 'tsc --noEmit'
    };
    fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2));
  "
}

# Create nodemon.json
cat >nodemon.json <<'EOF'
{
  "watch": ["src"],
  "ext": "ts",
  "exec": "ts-node src/index.ts"
}
EOF

# Create .gitignore
cat >.gitignore <<'EOF'
node_modules/
dist/
.env
.DS_Store
*.log
EOF

# Create README
cat >README.md <<EOF
# $PROJECT_NAME

Express + TypeScript application

## Getting Started

\`\`\`bash
# Install dependencies
npm install

# Run in development mode
npm run dev

# Build for production
npm run build

# Run production build
npm start
\`\`\`

## Scripts

- \`npm run dev\` - Start development server with hot reload
- \`npm run build\` - Build for production
- \`npm start\` - Run production build
- \`npm run type-check\` - Type check without emitting files

## API Endpoints

- \`GET /\` - Hello world
- \`GET /health\` - Health check
EOF

echo ""
echo "✅ Project created successfully!"
echo ""
echo "To get started:"
echo "  cd $PROJECT_NAME"
echo "  npm run dev"
echo ""
