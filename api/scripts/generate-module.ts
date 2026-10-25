import * as fs from 'fs';
import * as path from 'path';

const rawModuleName = process.argv[2];

if (!rawModuleName) {
  console.error(
    '[ERROR]: Please enter the module name! Example: npm run g:module user',
  );
  process.exit(1);
}

const moduleName = rawModuleName.toLowerCase();
const pascalName = moduleName.charAt(0).toUpperCase() + moduleName.slice(1);

const moduleDir = path.join(process.cwd(), 'src', 'modules', moduleName);

const structure = {
  dirs: [
    'domain/entities',
    'domain/repositories',
    'domain/value-objects',
    'application/use-cases',
    'infrastructure/persistence/entities',
    'infrastructure/persistence/mappers',
    'infrastructure/persistence/repositories',
    'presentation/controllers',
    'presentation/dto',
  ],
  files: {
    [`domain/entities/${moduleName}.entity.ts`]: `export class ${pascalName}Entity {\n  constructor() {}\n}\n`,
    [`domain/repositories/${moduleName}.repository.ts`]: `export interface ${pascalName}Repository {\n  // Định nghĩa các port (interface) cho database\n}\n`,
    [`infrastructure/persistence/entities/${moduleName}.orm-entity.ts`]: `// Prisma hoặc TypeORM ORM Entity cho ${pascalName}\n`,
    [`infrastructure/persistence/entities/${moduleName}-profile.orm-entity.ts`]: `// Profile ORM Entity\n`,
    [`infrastructure/persistence/entities/${moduleName}-identity.orm-entity.ts`]: `// Identity ORM Entity\n`,
    [`presentation/controllers/${moduleName}.controller.ts`]: `import { Controller } from '@nestjs/common';\n\n@Controller('${moduleName}s')\nexport class ${pascalName}Controller {\n  constructor() {}\n}\n`,
  } as Record<string, string>,
};

structure.dirs.forEach((dir: string) => {
  const fullDir = path.join(moduleDir, dir);
  fs.mkdirSync(fullDir, { recursive: true });
});

for (const [filePath, content] of Object.entries(structure.files)) {
  const fullPath = path.join(moduleDir, filePath);
  if (!fs.existsSync(fullPath)) {
    fs.writeFileSync(fullPath, content, 'utf8');
  }
}

console.log(
  `[SUCCESS]: Module successfully created at: src/modules/${moduleName}`,
);
