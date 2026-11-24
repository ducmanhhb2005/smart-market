import {
  IsEmail,
  IsIn,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';

export class SendCodeDto {
  @IsEmail()
  @MaxLength(320)
  email: string;

  @IsIn(['verify', 'reset'])
  purpose: 'verify' | 'reset';
}

export class ConfirmCodeDto {
  @IsEmail()
  @MaxLength(320)
  email: string;

  @IsString()
  @Matches(/^\d{6}$/)
  code: string;
}

export class ResetPasswordDto extends ConfirmCodeDto {
  @IsString()
  @MinLength(8)
  @MaxLength(128)
  password: string;
}

export class ChangePasswordDto {
  @IsString()
  @MinLength(1)
  @MaxLength(128)
  currentPassword: string;

  @IsString()
  @MinLength(8)
  @MaxLength(128)
  password: string;
}
