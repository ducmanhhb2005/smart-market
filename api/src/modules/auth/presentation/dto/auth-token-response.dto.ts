export class AuthTokenResponseDto {
  accessToken: string;
  refreshToken: string;
  tokenType: string;
  expiresIn: number;

  constructor(props: {
    accessToken: string;
    refreshToken: string;
    expiresIn: number;
  }) {
    this.accessToken = props.accessToken;
    this.refreshToken = props.refreshToken;
    this.tokenType = 'Bearer';
    this.expiresIn = props.expiresIn;
  }
}
