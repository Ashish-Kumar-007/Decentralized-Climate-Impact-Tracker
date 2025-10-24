import axios from 'axios';

/**
 * Lighthouse Storage Integration
 * Utility for uploading metadata to IPFS using Lighthouse
 */
export class LighthouseStorage {
  private apiKey: string;
  private baseUrl: string = 'https://api.lighthouse.storage';

  constructor(apiKey: string) {
    this.apiKey = apiKey;
  }

  /**
   * Upload JSON metadata to IPFS
   * @param metadata JSON object to upload
   * @returns IPFS hash
   */
  async uploadMetadata(metadata: any): Promise<string> {
    try {
      const response = await axios.post(
        `${this.baseUrl}/api/v0/add`,
        JSON.stringify(metadata),
        {
          headers: {
            'Authorization': `Bearer ${this.apiKey}`,
            'Content-Type': 'application/json'
          }
        }
      );

      if (response.data && response.data.Hash) {
        return response.data.Hash;
      } else {
        throw new Error('Invalid response from Lighthouse API');
      }
    } catch (error) {
      console.error('Error uploading to Lighthouse:', error);
      throw new Error('Failed to upload metadata to IPFS');
    }
  }

  /**
   * Upload file to IPFS
   * @param file File to upload
   * @returns IPFS hash
   */
  async uploadFile(file: File): Promise<string> {
    try {
      const formData = new FormData();
      formData.append('file', file);

      const response = await axios.post(
        `${this.baseUrl}/api/v0/add`,
        formData,
        {
          headers: {
            'Authorization': `Bearer ${this.apiKey}`,
            'Content-Type': 'multipart/form-data'
          }
        }
      );

      if (response.data && response.data.Hash) {
        return response.data.Hash;
      } else {
        throw new Error('Invalid response from Lighthouse API');
      }
    } catch (error) {
      console.error('Error uploading file to Lighthouse:', error);
      throw new Error('Failed to upload file to IPFS');
    }
  }

  /**
   * Generate NFT metadata for climate impact milestone
   * @param actionType Type of climate action
   * @param carbonSaved Amount of carbon saved in grams
   * @param description Description of the action
   * @param milestone Milestone level achieved
   * @param imageHash IPFS hash of the image
   * @returns NFT metadata object
   */
  generateNFTMetadata(
    actionType: string,
    carbonSaved: number,
    description: string,
    milestone: string,
    imageHash?: string
  ): any {
    const baseMetadata = {
      name: `Climate Impact Milestone - ${milestone}`,
      description: description,
      image: imageHash ? `https://gateway.lighthouse.storage/ipfs/${imageHash}` : 'https://gateway.lighthouse.storage/ipfs/QmDefaultImageHash',
      attributes: [
        {
          trait_type: "Action Type",
          value: actionType
        },
        {
          trait_type: "Carbon Saved (grams)",
          value: carbonSaved.toString()
        },
        {
          trait_type: "Milestone",
          value: milestone
        },
        {
          trait_type: "Date",
          value: new Date().toISOString()
        },
        {
          trait_type: "Impact Score",
          value: this.calculateImpactScore(carbonSaved, actionType).toString()
        }
      ],
      external_url: "https://climate-impact-tracker.com",
      background_color: this.getBackgroundColor(actionType),
      animation_url: undefined
    };

    return baseMetadata;
  }

  /**
   * Calculate impact score based on carbon saved and action type
   * @param carbonSaved Amount of carbon saved
   * @param actionType Type of action
   * @returns Impact score (1-100)
   */
  private calculateImpactScore(carbonSaved: number, actionType: string): number {
    const baseScore = Math.min(carbonSaved / 1000, 100); // Base score from carbon saved
    
    // Multipliers based on action type
    const multipliers: { [key: string]: number } = {
      'transportation': 1.2,
      'energy': 1.5,
      'waste': 1.3,
      'food': 1.1,
      'other': 1.0
    };

    const multiplier = multipliers[actionType] || 1.0;
    return Math.min(Math.floor(baseScore * multiplier), 100);
  }

  /**
   * Get background color for NFT based on action type
   * @param actionType Type of action
   * @returns Hex color code
   */
  private getBackgroundColor(actionType: string): string {
    const colors: { [key: string]: string } = {
      'transportation': '#4CAF50', // Green
      'energy': '#FF9800', // Orange
      'waste': '#9C27B0', // Purple
      'food': '#2196F3', // Blue
      'other': '#607D8B' // Blue Grey
    };

    return colors[actionType] || '#607D8B';
  }

  /**
   * Upload complete NFT metadata to IPFS
   * @param actionType Type of climate action
   * @param carbonSaved Amount of carbon saved in grams
   * @param description Description of the action
   * @param milestone Milestone level achieved
   * @param imageHash Optional IPFS hash of the image
   * @returns IPFS hash of the metadata
   */
  async uploadNFTMetadata(
    actionType: string,
    carbonSaved: number,
    description: string,
    milestone: string,
    imageHash?: string
  ): Promise<string> {
    const metadata = this.generateNFTMetadata(
      actionType,
      carbonSaved,
      description,
      milestone,
      imageHash
    );

    return await this.uploadMetadata(metadata);
  }

  /**
   * Get IPFS URL for a hash
   * @param hash IPFS hash
   * @returns Full IPFS URL
   */
  getIPFSUrl(hash: string): string {
    return `https://gateway.lighthouse.storage/ipfs/${hash}`;
  }

  /**
   * Verify IPFS hash exists
   * @param hash IPFS hash to verify
   * @returns True if hash exists
   */
  async verifyHash(hash: string): Promise<boolean> {
    try {
      const response = await axios.get(this.getIPFSUrl(hash), {
        timeout: 10000
      });
      return response.status === 200;
    } catch (error) {
      return false;
    }
  }
}

// Export singleton instance
export const lighthouseStorage = new LighthouseStorage(
  process.env.LIGHTHOUSE_API_KEY || ''
);
