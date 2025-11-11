## Overview

This PR implements a complete parametric insurance system for landslide risk management on the Stacks blockchain. The system uses rainfall intensity-duration thresholds, geological susceptibility mapping, and automated payout mechanisms to provide rapid disaster relief without traditional claims processing.

## Changes

### New Smart Contracts

#### 1. rainfall-id-oracle.clar (304 lines)
Environmental monitoring oracle that tracks:
- **Rainfall data**: Intensity (mm/hour), duration, and cumulative measurements
- **Soil conditions**: Saturation levels and moisture content
- **Slope characteristics**: Angle, aspect, and elevation
- **ID curve calculations**: Determines when rainfall patterns exceed landslide risk thresholds
- **Composite risk scoring**: Weighted algorithm combining all environmental factors

**Key features:**
- Authorized oracle management system
- Real-time data validation with freshness checks
- Threshold-based risk assessment
- 0-100 risk scoring with configurable parameters

#### 2. susceptibility-map.clar (376 lines)
Geographical risk assessment system managing:
- **Lithology data**: Rock type, weathering degree, permeability, and stability scores
- **Land cover analysis**: Vegetation density, root strength, and protective value
- **Infrastructure risks**: Road cuts, slope angles, and drainage quality
- **Composite risk levels**: 5-tier classification (very-low to very-high)

**Key features:**
- Area registration with GPS coordinates
- Multi-factor risk calculation (lithology 40%, land cover 35%, infrastructure 25%)
- Risk level tracking and statistics
- Authorized assessor management

#### 3. trigger-payouts.clar (369 lines)
Automated payout distribution contract providing:
- **Community fund management**: STX contributions and balance tracking
- **Trigger event system**: Links high-risk areas to payout eligibility
- **Tiered payouts**: 1-10 STX based on risk severity
- **Claim processing**: Validates eligibility and executes transfers
- **Cooldown mechanisms**: Prevents rapid fund drainage (24-hour default)

**Key features:**
- Community registration linked to geographical areas
- Event-driven payout triggers
- Comprehensive claim validation
- Emergency withdrawal controls
- Contributor tracking and history

### Additional Files

- **Test scaffolding**: TypeScript test files for all three contracts
- **Clarinet configuration**: Updated `Clarinet.toml` with contract definitions
- **Helper scripts**: PowerShell utilities for development

## System Architecture

```
Rainfall Data → rainfall-id-oracle → Risk Assessment
                                           ↓
Terrain Factors → susceptibility-map → Area Classification
                                           ↓
                                    trigger-payouts
                                           ↓
                                  Automatic Payouts
```

## Technical Implementation

### Data Integrity
- All contracts use `stacks-block-height` for timestamp consistency
- Input validation on all public functions
- Boundary checks for percentages (0-100), angles (0-90), etc.

### Security Measures
- Owner-only administrative functions
- Authorized oracle/assessor systems
- No cross-contract calls (standalone security)
- Cooldown periods prevent gaming
- Emergency mode for fund protection

### Smart Contract Statistics
- **Total lines**: 1,049 (pure Clarity)
- **Public functions**: 35
- **Read-only functions**: 26
- **Private functions**: 6
- **Data maps**: 15
- **✅ All contracts pass `clarinet check`**

## Testing

Run validation:
```bash
clarinet check
```

Expected output: ✔ 3 contracts checked (with acceptable warnings for input validation)

## Use Cases

1. **Community Protection**: Villages pool funds and receive automatic payouts during landslide events
2. **Agricultural Insurance**: Farmers protect against crop damage from landslides
3. **Infrastructure Coverage**: Road/utility providers hedge against damage costs
4. **Development Projects**: Construction in hilly terrain with parametric risk coverage

## Configuration

### Default Thresholds
- Rainfall: 50 mm/hour
- Duration: 24 hours
- Soil saturation: 80%
- Critical slope angle: 35°
- Min payout risk score: 60/100
- Claim cooldown: 144 blocks (~24 hours)

### Payout Tiers (micro-STX)
- Low risk: 1,000,000 (1 STX)
- Moderate: 3,000,000 (3 STX)
- High: 5,000,000 (5 STX)
- Critical: 10,000,000 (10 STX)

## Future Enhancements

- Multi-oracle consensus for data verification
- Integration with weather APIs
- Mobile app for community participation
- DAO governance for threshold adjustments
- Historical event analytics

## Benefits

✅ **Transparent**: All parameters visible on-chain
✅ **Fast**: Immediate payouts when triggered
✅ **Fair**: Objective criteria eliminate disputes
✅ **Accessible**: No traditional insurance barriers
✅ **Verifiable**: Complete audit trail

## Documentation

Complete system documentation available in README.md including:
- Problem statement and solution approach
- Detailed contract descriptions
- Installation and deployment instructions
- Security considerations
- Contributing guidelines

---

**Impact**: This system can provide rapid disaster relief to communities at risk of landslides, replacing slow traditional insurance with instant, transparent, blockchain-based protection.
